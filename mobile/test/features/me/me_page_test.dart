import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/account/account_page.dart';
import 'package:jiyun_app_client/features/addresses/addresses_page.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/data/me_provider.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/favorites/favorites_page.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/fill_buy/fill_buy_page.dart';
import 'package:jiyun_app_client/features/freight/freight_estimator_page.dart';
import 'package:jiyun_app_client/features/help_center/help_center_page.dart';
import 'package:jiyun_app_client/features/history/browsing_history_page.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/me/widgets/me_header.dart';
import 'package:jiyun_app_client/features/me/widgets/me_sections.dart';
import 'package:jiyun_app_client/features/purchase_orders/purchase_orders_page.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_data.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_method_page.dart';
import 'package:jiyun_app_client/features/wallet/wallet_transactions_page.dart';
import 'package:jiyun_app_client/gen/account/models/me.dart';
import 'package:jiyun_app_client/gen/payments/models/payment_options.dart';
import 'package:jiyun_app_client/shared/widgets/app_tab_bar.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_adapter.dart';
import '../auth/auth_test_support.dart';
import '../forwarding/forwarding_test_support.dart' show pageReply;
import '../home/home_test_support.dart';
import '../purchase_orders/purchase_order_test_support.dart' show ordersPage;
import 'me_test_support.dart' show fakeMe, meSummaryOverrides;

/// The whole app on the Me tab with the wallet and count requests answered
/// locally (no EasyLocalization widget, so many tests fit in one file).
Future<HomeFixture> _open(
  WidgetTester tester, {
  String? token = 'stored',
  List<Override>? summary,
  List<Override> extra = const [],
  int unread = 0,
  double height = 1500,
  SessionStore? sessionStore,
  MockAuthRepository? repository,
  FakeHttpClientAdapter? http,
  bool useRealAuth = false,
}) async {
  final repo = repository ?? MockAuthRepository();
  if (repository == null) {
    when(repo.fetchMe).thenAnswer((_) async => fakeMe());
  }
  final f = HomeFixture(
    token: token,
    sessionStore: sessionStore,
    unread: unread,
    extraOverrides: [
      if (!useRealAuth) authRepositoryProvider.overrideWithValue(repo),
      securityConfigProvider.overrideWith(
        (ref) async => const SecurityConfig(),
      ),
      ...(summary ?? meSummaryOverrides()),
      ...extra,
    ],
  );
  startAtHome(tester);
  // The Me tab is a long page: a tall surface shows all of it.
  tester.view.physicalSize = Size(390, height);
  final app = await f.app();
  if (http != null) f.container.read(dioProvider).httpClientAdapter = http;
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Me'));
  await _settle(tester);
  return f;
}

/// Skeletons animate forever, so `pumpAndSettle` would time out while one is
/// showing.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The badge text inside the tile labelled [label], or null.
String? _badge(WidgetTester tester, String label) {
  final tile = find.ancestor(
    of: find.text(label),
    matching: find.byType(GestureDetector),
  );
  final texts = find.descendant(of: tile.first, matching: find.byType(Text));
  final all = tester.widgetList<Text>(texts).map((t) => t.data).toList();
  // [badge?, label].
  return all.length > 1 ? all.first : null;
}

const _storage = FlutterSecureStorage();
const _profileKey = 'me_cache_test';
const _tokenKey = 'session_token_test';

Future<HomeFixture> _openWithProfileStore(
  WidgetTester tester, {
  String? cache,
  MockAuthRepository? repository,
  FakeHttpClientAdapter? http,
}) {
  FlutterSecureStorage.setMockInitialValues({
    _tokenKey: 'stored',
    _profileKey: ?cache,
  });
  return _open(
    tester,
    repository: repository,
    http: http,
    sessionStore: SessionStore(_storage, environment: 'test'),
    useRealAuth: http != null,
  );
}

final _profileSkeleton = find.descendant(
  of: find.byType(MeProfile),
  matching: find.byType(SkeletonBox),
);

void main() {
  homeTestSetUp();

  group('cached wallet', () {
    const walletKey = 'wallet_cache_test';

    testWidgets('shows the stored balance until the request answers', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({
        _tokenKey: 'stored',
        walletKey: jsonEncode({'balanceMinor': 5000, 'currency': 'USD'}),
      });
      final remote = Completer<MeWallet?>();
      await _open(
        tester,
        sessionStore: SessionStore(_storage, environment: 'test'),
        summary: meSummaryOverrides(wallet: () => remote.future),
      );
      expect(find.text('50.00'), findsOneWidget);
      expect(find.text('0.00'), findsNothing);

      remote.complete(const MeWallet(balanceMinor: 12840, currency: 'USD'));
      await _settle(tester);
      expect(find.text('128.40'), findsOneWidget);
      expect(find.text('50.00'), findsNothing);
    });

    test(
      'is bound to the session token and cleared by a new sign-in',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final store = SessionStore(_storage, environment: 'test');
        await store.write('a');
        await store.writeWallet('a', '{"balanceMinor":1,"currency":"USD"}');
        expect(await store.readWallet('a'), isNotNull);
        expect(await store.readWallet('b'), isNull);
        await store.writeWallet('b', '{"balanceMinor":2,"currency":"USD"}');
        expect(await store.readWallet('a'), contains('"balanceMinor":1'));

        await store.write('b');
        expect(await store.readWallet('b'), isNull);
        await store.writeWallet('b', '{"balanceMinor":3,"currency":"USD"}');
        await store.clear();
        expect(await _storage.read(key: walletKey), isNull);
      },
    );
  });

  group('cached profile', () {
    final cached = fakeMe().copyWith(name: 'Cached Name');

    testWidgets('shows on cold start, then updates from the network', (
      tester,
    ) async {
      final remote = Completer<Me>();
      final repo = MockAuthRepository();
      when(repo.fetchMe).thenAnswer((_) => remote.future);
      await _openWithProfileStore(
        tester,
        cache: jsonEncode(cached.toJson()),
        repository: repo,
      );

      expect(find.text(cached.name), findsOneWidget);
      expect(_profileSkeleton, findsNothing);
      verify(repo.fetchMe).called(1);

      remote.complete(fakeMe());
      await tester.pumpAndSettle();
      expect(find.text('Alex Chen'), findsOneWidget);
      expect(find.text(cached.name), findsNothing);
      expect(await _storage.read(key: _profileKey), jsonEncode(fakeMe()));
    });

    testWidgets('a cache miss shows the skeleton and persists the response', (
      tester,
    ) async {
      final remote = Completer<Me>();
      final repo = MockAuthRepository();
      when(repo.fetchMe).thenAnswer((_) => remote.future);
      await _openWithProfileStore(tester, repository: repo);
      expect(_profileSkeleton, findsWidgets);

      remote.complete(fakeMe());
      await tester.pumpAndSettle();
      expect(find.text('Alex Chen'), findsOneWidget);
      expect(_profileSkeleton, findsNothing);
      final json = await _storage.read(key: _profileKey);
      expect(Me.fromJson(jsonDecode(json!) as Map<String, Object?>), fakeMe());
    });

    testWidgets('switching accounts discards the old profile and late reply', (
      tester,
    ) async {
      final oldRequest = Completer<Me>();
      final newRequest = Completer<Me>();
      final repo = MockAuthRepository();
      final requests = [oldRequest.future, newRequest.future].iterator;
      when(repo.fetchMe).thenAnswer((_) {
        expect(requests.moveNext(), isTrue);
        return requests.current;
      });
      final f = await _openWithProfileStore(
        tester,
        cache: jsonEncode(cached.toJson()),
        repository: repo,
      );
      expect(find.text(cached.name), findsOneWidget);

      final session = f.container.read(sessionProvider.notifier);
      await session.signIn('another-token');
      await tester.pump();
      await tester.pump();
      expect(find.text(cached.name), findsNothing);
      expect(_profileSkeleton, findsWidgets);
      expect(await _storage.read(key: _profileKey), isNull);

      oldRequest.complete(fakeMe());
      await tester.pump();
      expect(find.text('Alex Chen'), findsNothing);
      expect(await _storage.read(key: _profileKey), isNull);

      final another = fakeMe().copyWith(id: 'u2', name: 'Another Customer');
      newRequest.complete(another);
      await tester.pumpAndSettle();
      expect(find.text(another.name), findsOneWidget);
      expect(await _storage.read(key: _profileKey), jsonEncode(another));

      await session.signOut();
      await tester.pumpAndSettle();
      expect(find.text(another.name), findsNothing);
      expect(await _storage.read(key: _profileKey), isNull);
    });

    for (final corrupt in ['{', '{}']) {
      testWidgets('discards invalid cached profile ($corrupt)', (tester) async {
        final remote = Completer<Me>();
        final repo = MockAuthRepository();
        when(repo.fetchMe).thenAnswer((_) => remote.future);
        await _openWithProfileStore(tester, cache: corrupt, repository: repo);
        expect(await _storage.read(key: _profileKey), isNull);
        expect(_profileSkeleton, findsWidgets);

        remote.complete(fakeMe());
        await tester.pumpAndSettle();
        expect(find.text('Alex Chen'), findsOneWidget);
      });
    }

    testWidgets('keeps the cached profile when the background request fails', (
      tester,
    ) async {
      final remote = Completer<Me>();
      final repo = MockAuthRepository();
      when(repo.fetchMe).thenAnswer((_) => remote.future);
      final json = jsonEncode(cached.toJson());
      final f = await _openWithProfileStore(
        tester,
        cache: json,
        repository: repo,
      );
      final failure = expectLater(
        f.container.read(meProvider.future),
        throwsA(isA<NetworkFailure>()),
      );
      remote.completeError(const NetworkFailure());
      await tester.pumpAndSettle();
      await failure;

      expect(find.text(cached.name), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(await _storage.read(key: _profileKey), json);
    });

    testWidgets('pull-to-refresh waits for the new network response', (
      tester,
    ) async {
      final remote = Completer<Me>();
      final repo = MockAuthRepository();
      when(repo.fetchMe).thenAnswer((_) async => cached);
      await _openWithProfileStore(tester, repository: repo);
      when(repo.fetchMe).thenAnswer((_) => remote.future);

      final scrollView = tester.widget<CustomScrollView>(
        find.byType(CustomScrollView),
      );
      final control = scrollView.slivers
          .whereType<CupertinoSliverRefreshControl>()
          .single;
      var done = false;
      final refresh = control.onRefresh!().then((_) => done = true);
      await tester.pump();
      expect(done, isFalse);
      expect(find.text(cached.name), findsOneWidget);
      expect(_profileSkeleton, findsNothing);

      remote.complete(fakeMe());
      await tester.pumpAndSettle();
      await refresh;
      expect(find.text('Alex Chen'), findsOneWidget);
      expect(await _storage.read(key: _profileKey), jsonEncode(fakeMe()));
    });

    testWidgets('a 401 ends the session and removes the cached profile', (
      tester,
    ) async {
      final http = FakeHttpClientAdapter()
        ..enqueue(
          FakeReply.json(
            {
              'error': {
                'code': 'UNAUTHENTICATED',
                'message': 'Please sign in.',
              },
              'requestId': 'req_expired',
            },
            status: 401,
            delay: const Duration(seconds: 1),
          ),
        );
      final f = await _openWithProfileStore(
        tester,
        cache: jsonEncode(cached),
        http: http,
      );
      expect(find.text(cached.name), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.container.read(sessionProvider), isA<SignedOut>());
      expect(find.text(cached.name), findsNothing);
      expect(await _storage.read(key: _profileKey), isNull);
      expect(await _storage.read(key: _tokenKey), isNull);
    });
  });

  group('signed in', () {
    testWidgets('profile: initials, name and member code', (tester) async {
      await _open(tester);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Alex Chen'), findsOneWidget);
      expect(find.text('Member HB10293'), findsOneWidget);
    });

    testWidgets('wallet card shows the customer wallet balance', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Wallet balance'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('128.40'), findsOneWidget);
      expect(find.text('Top Up'), findsOneWidget);
    });

    testWidgets('the cards list every entry', (tester) async {
      await _open(tester);
      for (final label in [
        'Purchase Orders',
        'Forwarding',
        'Services',
        'Pending Payment',
        'Awaiting receipt',
        'Stored',
        'Returns and Refunds',
        'Warehouse',
        'Processing',
        'Pending payment',
        'Pending Shipment',
        'On the Way',
        'Received',
        'Addresses',
        'Favorites',
        'History',
        'Help center',
        'Freight Estimator',
        'Fill&buy',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('View all'), findsNWidgets(2));
    });

    testWidgets('badges come from the nav and purchase order counts', (
      tester,
    ) async {
      await _open(tester);
      // The website's tabs and sidebar: pending payment orders, warehouse
      // (received parcels) and pending payment shipments. Zero and unmapped: no badge.
      expect(_badge(tester, 'Pending Payment'), '2');
      expect(_badge(tester, 'Warehouse'), '6');
      expect(_badge(tester, 'Pending payment'), '1');
      expect(_badge(tester, 'Returns and Refunds'), isNull);
      expect(_badge(tester, 'Awaiting receipt'), isNull);
      expect(_badge(tester, 'Stored'), isNull);
      expect(_badge(tester, 'Processing'), isNull);
      expect(_badge(tester, 'On the Way'), isNull);
    });

    testWidgets('a count above 99 shows 99+', (tester) async {
      await _open(
        tester,
        summary: meSummaryOverrides(
          nav: () async => (warehouseParcels: 120, unpaidShipments: 0),
        ),
      );
      expect(_badge(tester, 'Warehouse'), '99+');
      expect(_badge(tester, 'Pending payment'), isNull);
    });

    testWidgets('badges appear only after their count requests answer', (
      tester,
    ) async {
      final nav = Completer<({int warehouseParcels, int unpaidShipments})?>();
      final wallet = Completer<MeWallet?>();
      const delay = Duration(seconds: 2);
      final http = FakeHttpClientAdapter()
        ..enqueue(
          FakeReply.json({
            'data': {
              'all': 7,
              'awaiting_payment': 2,
              'pending': 0,
              'buying': 0,
              'transit': 0,
              'partial': 0,
              'stocked': 0,
              'packed': 0,
              'shipped': 0,
              'exception': 0,
              'after': 5,
              'cancelled': 0,
              'awaiting_receipt': 0,
            },
            'requestId': 'req_order_counts',
          }, delay: delay),
        );
      await _open(
        tester,
        http: http,
        summary: [
          meNavCountsProvider.overrideWith((ref) => nav.future),
          meWalletProvider.overrideWith((ref) => wallet.future),
        ],
      );
      expect(http.requests.single.method, 'GET');
      expect(http.last.path, '/api/purchase-orders/counts');
      expect(
        find.descendant(
          of: find.byType(MeSectionCard),
          matching: find.byType(SkeletonBox),
        ),
        findsNothing,
      );
      // The wallet shows 0.00 while loading, so no skeleton anywhere.
      expect(find.byType(SkeletonBox), findsNothing);
      expect(_badge(tester, 'Pending Payment'), isNull);
      expect(_badge(tester, 'Warehouse'), isNull);
      expect(_badge(tester, 'Pending payment'), isNull);

      nav.complete((warehouseParcels: 4, unpaidShipments: 0));
      wallet.complete(const MeWallet(balanceMinor: 12840, currency: 'USD'));
      await tester.pump(delay);
      await _settle(tester);
      expect(_badge(tester, 'Warehouse'), '4');
      expect(_badge(tester, 'Pending Payment'), '2');
      expect(_badge(tester, 'Returns and Refunds'), isNull);
      expect(find.byType(SkeletonBox), findsNothing);
    });

    testWidgets('failed counts leave the page and show no badges', (
      tester,
    ) async {
      await _open(
        tester,
        summary: meSummaryOverrides(
          nav: () => Future.error(Exception('down')),
          orders: () => Future.error(Exception('down')),
        ),
      );
      expect(find.text('Alex Chen'), findsOneWidget);
      expect(find.text('128.40'), findsOneWidget);
      expect(_badge(tester, 'Warehouse'), isNull);
      expect(_badge(tester, 'Pending Payment'), isNull);
    });

    testWidgets('a failed wallet offers a retry instead of an amount', (
      tester,
    ) async {
      var calls = 0;
      await _open(
        tester,
        summary: meSummaryOverrides(
          wallet: () async {
            calls++;
            if (calls == 1) throw Exception('down');
            return const MeWallet(balanceMinor: 500, currency: 'USD');
          },
        ),
      );
      expect(find.text('128.40'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('5.00'), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets('the wallet shows 0.00, not a skeleton, until the balance', (
      tester,
    ) async {
      final wallet = Completer<MeWallet?>();
      await _open(
        tester,
        summary: meSummaryOverrides(wallet: () => wallet.future),
      );
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text('128.40'), findsNothing);
      wallet.complete(const MeWallet(balanceMinor: 12840, currency: 'USD'));
      await _settle(tester);
      expect(find.text('128.40'), findsOneWidget);
    });

    testWidgets('the Me tab has no Messages button', (tester) async {
      await _open(tester, unread: 3);
      expect(find.byKey(const ValueKey('me-messages')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Messages')), findsNothing);
    });

    testWidgets('scrolling pins the user name and settings gear', (
      tester,
    ) async {
      await _open(tester, height: 600);
      final settings = find.byKey(const ValueKey('me-settings-compact'));
      final name = find.descendant(
        of: find.byType(MeCompactHeader),
        matching: find.text('Alex Chen'),
      );
      expect(settings, findsNothing);
      expect(name, findsNothing);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -220));
      await tester.pumpAndSettle();
      expect(name.hitTestable(), findsOneWidget);
      expect(settings.hitTestable(), findsOneWidget);

      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);
    });

    testWidgets('the compact header stays pinned at the bottom', (
      tester,
    ) async {
      await _open(tester, height: 420);
      final list = find.byType(CustomScrollView);
      final position = tester
          .widget<CustomScrollView>(list)
          .controller!
          .position;
      final fullHeaderSliver = tester.renderObject<RenderSliver>(
        find.ancestor(
          of: find.byType(MeHeaderFrame),
          matching: find.byType(SliverToBoxAdapter),
        ),
      );
      final settings = find.byKey(const ValueKey('me-settings-compact'));

      await tester.drag(list, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(settings.hitTestable(), findsOneWidget);

      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(position.pixels, position.maxScrollExtent);
      expect(fullHeaderSliver.geometry!.cacheExtent, 0);
      expect(
        find
            .descendant(
              of: find.byType(MeCompactHeader),
              matching: find.text('Alex Chen'),
            )
            .hitTestable(),
        findsOneWidget,
      );
      expect(settings.hitTestable(), findsOneWidget);

      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);
    });

    testWidgets('the wallet card opens full-screen transaction history', (
      tester,
    ) async {
      final f = await _open(tester);
      final http = FakeHttpClientAdapter()
        ..enqueue(
          FakeReply.json({
            'data': {'items': [], 'page': 1, 'pageSize': 20, 'total': 0},
            'requestId': 'req_wallet',
          }),
        );
      f.container.read(dioProvider).httpClientAdapter = http;
      await tester.tap(find.text('Wallet balance'));
      await tester.pumpAndSettle();

      expect(find.byType(WalletTransactionsPage), findsOneWidget);
      expect(find.byType(AppTabBar), findsNothing);
      expect(find.text('No wallet transactions'), findsOneWidget);
      expect(http.last.path, '/api/wallet/transactions');
      expect(f.toaster.messages, isEmpty);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AppTabBar), findsOneWidget);
      expect(find.text('Wallet balance'), findsOneWidget);
    });

    testWidgets('the settings gear opens My account', (tester) async {
      final f = await _open(tester);
      await tester.tap(find.byKey(const ValueKey('me-settings')));
      await tester.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);
      expect(f.toaster.messages, isEmpty);
    });

    group('Forwarding', () {
      Future<(HomeFixture, FakeHttpClientAdapter)> openForwarding(
        WidgetTester tester,
      ) async {
        final f = await _open(tester);
        final http = FakeHttpClientAdapter();
        f.container.read(dioProvider).httpClientAdapter = http;
        return (f, http);
      }

      // Each tile opens its own tab: the Warehouse tab, or the shipments
      // status of the website's Parcel tabs.
      final tiles = {
        'Warehouse': ('/api/packages', 'received'),
        'Processing': ('/api/shipments', 'consolidating'),
        'Pending payment': ('/api/shipments', 'to_pay'),
        'Pending Shipment': ('/api/shipments', 'ready_to_ship'),
        'On the Way': ('/api/shipments', 'in_transit'),
        'Received': ('/api/shipments', 'completed'),
      };
      for (final MapEntry(key: label, value: (path, status)) in tiles.entries) {
        testWidgets('"$label" opens its tab', (tester) async {
          final (f, http) = await openForwarding(tester);
          http.enqueue(pageReply([]));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(find.byType(ForwardingPage), findsOneWidget);
          expect(find.byType(AppTabBar), findsNothing);
          expect(http.last.path, path);
          expect(http.last.queryParameters['status'], status);
          expect(f.toaster.messages, isEmpty);

          await tester.tap(find.bySemanticsLabel('Back'));
          await tester.pumpAndSettle();
          expect(find.byType(AppTabBar), findsOneWidget);
        });
      }

      testWidgets('View all opens the Forwarding page', (tester) async {
        final (f, http) = await openForwarding(tester);
        http.enqueue(pageReply([]));
        await tester.tap(find.text('View all').last);
        await tester.pumpAndSettle();
        expect(find.byType(ForwardingPage), findsOneWidget);
        expect(http.last.path, '/api/packages');
        expect(f.toaster.messages, isEmpty);
      });
    });

    group('Purchase Orders', () {
      Future<(HomeFixture, FakeHttpClientAdapter)> openOrders(
        WidgetTester tester,
      ) async {
        final f = await _open(tester);
        final http = FakeHttpClientAdapter();
        f.container.read(dioProvider).httpClientAdapter = http;
        return (f, http);
      }

      final tiles = {
        'Pending Payment': 'awaiting_payment',
        'Awaiting receipt': 'awaiting_receipt',
        'Stored': 'stocked',
        'Returns and Refunds': 'after',
      };
      for (final MapEntry(key: label, value: status) in tiles.entries) {
        testWidgets('"$label" opens the list on its tab', (tester) async {
          final (f, http) = await openOrders(tester);
          http.enqueue(ordersPage([]));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(find.byType(PurchaseOrdersPage), findsOneWidget);
          expect(find.byType(AppTabBar), findsNothing);
          expect(http.last.path, '/api/purchase-orders');
          expect(http.last.queryParameters['status'], status);
          expect(f.toaster.messages, isEmpty);

          await tester.tap(find.bySemanticsLabel('Back'));
          await tester.pumpAndSettle();
          expect(find.byType(AppTabBar), findsOneWidget);
        });
      }

      testWidgets('View all opens the list on ALL', (tester) async {
        final (f, http) = await openOrders(tester);
        http.enqueue(ordersPage([]));
        await tester.tap(find.text('View all').first);
        await tester.pumpAndSettle();
        expect(find.byType(PurchaseOrdersPage), findsOneWidget);
        expect(http.last.queryParameters.containsKey('status'), isFalse);
        expect(f.toaster.messages, isEmpty);
      });
    });

    final services = <String, Type>{
      'Addresses': AddressesPage,
      'Favorites': FavoritesPage,
      'History': BrowsingHistoryPage,
      'Help center': HelpCenterPage,
      'Freight Estimator': FreightEstimatorPage,
      'Fill&buy': FillBuyPage,
    };
    for (final MapEntry(key: label, value: page) in services.entries) {
      testWidgets('Services "$label" opens its page', (tester) async {
        final f = await _open(tester);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.byWidgetPredicate((w) => w.runtimeType == page), findsOne);
        expect(f.toaster.messages, isEmpty);
      });
    }

    testWidgets('pull to refresh reloads the profile, wallet and counts', (
      tester,
    ) async {
      var wallets = 0;
      var navs = 0;
      var orders = 0;
      var profiles = 0;
      final repo = MockAuthRepository();
      when(repo.fetchMe).thenAnswer((_) async {
        profiles++;
        return fakeMe();
      });
      await _open(
        tester,
        repository: repo,
        summary: meSummaryOverrides(
          wallet: () async {
            wallets++;
            return const MeWallet(balanceMinor: 100, currency: 'USD');
          },
          nav: () async {
            navs++;
            return (warehouseParcels: 1, unpaidShipments: 1);
          },
          orders: () async {
            orders++;
            return 1;
          },
        ),
      );
      final before = [profiles, wallets, navs, orders];

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(
        [profiles, wallets, navs, orders],
        [for (final n in before) n + 1],
      );
    });

    testWidgets('Logout moved to My account', (tester) async {
      await _open(tester);
      expect(find.text('Logout'), findsNothing);
    });
  });

  group('top up', () {
    Future<HomeFixture> openSheet(WidgetTester tester) async {
      final f = await _open(
        tester,
        extra: [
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
        ],
      );
      await tester.tap(find.text('Top Up'));
      await tester.pumpAndSettle();
      return f;
    }

    testWidgets('the sheet shows the wallet currency and the amount field', (
      tester,
    ) async {
      await openSheet(tester);
      expect(find.text('Top Up'), findsNWidgets(2));
      expect(find.text('USD'), findsNWidgets(2));
      expect(find.text('Custom recharge amount'), findsOneWidget);
      expect(find.text('Recharge'), findsOneWidget);
    });

    for (final text in ['', '0', '0.00', '.', '1.234', '1..2']) {
      testWidgets('"$text" asks for an amount and keeps the sheet', (
        tester,
      ) async {
        final f = await openSheet(tester);
        if (text.isNotEmpty) {
          await tester.enterText(find.byType(TextField), text);
        }
        await tester.tap(find.text('Recharge'));
        await tester.pump();
        expect(f.toaster.messages, ['info: Please enter a recharge amount']);
        expect(find.byType(TextField), findsOneWidget);
      });
    }

    testWidgets('letters are not typed', (tester) async {
      final f = await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.tap(find.text('Recharge'));
      await tester.pump();
      expect(f.toaster.messages, ['info: Please enter a recharge amount']);
    });

    for (final text in ['50', '0.5', '12.34', '7.']) {
      testWidgets('"$text"', (tester) async {
        final f = await openSheet(tester);
        await tester.enterText(find.byType(TextField), text);
        await tester.tap(find.text('Recharge'));
        await tester.pumpAndSettle();
        if (text == '7.') {
          // "7." has no decimals: the website's pattern rejects it.
          expect(f.toaster.messages, ['info: Please enter a recharge amount']);
          return;
        }
        final page = tester.widget<TopUpMethodPage>(
          find.byType(TopUpMethodPage),
        );
        expect(page.amount, text);
        expect(page.purchase, isNull);
        expect(f.toaster.messages, isEmpty);
        expect(find.byType(TextField), findsNothing);
      });
    }

    testWidgets('Close dismisses the sheet without a toast', (tester) async {
      final f = await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('top-up-close')));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(f.toaster.messages, isEmpty);
    });
  });

  group('signed out', () {
    testWidgets('guest header, no wallet, no badges', (tester) async {
      await _open(tester, token: null);
      expect(find.text('Welcome! Join us to get started'), findsOneWidget);
      expect(find.byKey(const ValueKey('me-settings-compact')), findsNothing);
      expect(find.text('Wallet balance'), findsNothing);
      expect(find.text('Top Up'), findsNothing);
      expect(find.text('Purchase Orders'), findsOneWidget);
      expect(find.text('Warehouse'), findsOneWidget);
      expect(find.byType(MeTile), findsNothing);
      expect(_badge(tester, 'Warehouse'), isNull);
      expect(_badge(tester, 'Pending Payment'), isNull);
      expect(find.text('Logout'), findsNothing);
    });

    for (final label in [
      'Warehouse',
      'Pending Payment',
      'Addresses',
      'Favorites',
      'History',
    ]) {
      testWidgets('tapping "$label" opens sign in', (tester) async {
        await _open(tester, token: null);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text('Welcome back'), findsOneWidget);
      });
    }

    testWidgets('Help center opens without signing in', (tester) async {
      await _open(tester, token: null);
      await tester.tap(find.text('Help center'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpCenterPage), findsOneWidget);
      expect(find.text('Welcome back'), findsNothing);
    });

    testWidgets('Freight Estimator opens without signing in', (tester) async {
      await _open(tester, token: null);
      await tester.tap(find.text('Freight Estimator'));
      await tester.pumpAndSettle();
      expect(find.byType(FreightEstimatorPage), findsOneWidget);
      expect(find.text('Welcome back'), findsNothing);
    });

    testWidgets('View all opens sign in too', (tester) async {
      await _open(tester, token: null);
      await tester.tap(find.text('View all').first);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('the Forwarding entries and View all open sign in', (
      tester,
    ) async {
      final f = await _open(tester, token: null);
      await tester.tap(find.text('Warehouse'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      f.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
