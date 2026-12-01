import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/auth_redirect.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fakes.dart';

const _protected = ['/secret'];

String? _redirect(SessionState session, String location) => authRedirect(
  session: session,
  location: Uri.parse(location),
  protectedPrefixes: _protected,
);

void main() {
  group('authRedirect', () {
    test('does nothing while the session is loading', () {
      const loading = SessionLoading();
      expect(_redirect(loading, '/secret'), isNull);
      expect(_redirect(loading, '/login'), isNull);
      expect(_redirect(loading, '/me'), isNull);
    });

    test('the tabs and search are public; messages need a session', () {
      expect(protectedPathPrefixes, contains('/messages'));
      for (final path in [
        '/',
        '/categories',
        '/cart',
        '/me',
        '/search',
        '/freight-estimation',
      ]) {
        expect(
          authRedirect(session: const SignedOut(), location: Uri.parse(path)),
          isNull,
          reason: path,
        );
      }
      final to = authRedirect(
        session: const SignedOut(),
        location: Uri.parse('/messages'),
      );
      expect(Uri.parse(to!).queryParameters['from'], '/messages');
    });

    test('checkout and payment preserve the route through sign in', () {
      for (final path in ['/checkout?draft=quote', '/payment?id=order']) {
        final redirect = authRedirect(
          session: const SignedOut(),
          location: Uri.parse(path),
        );
        expect(Uri.parse(redirect!).path, '/login');
        expect(Uri.parse(redirect).queryParameters['from'], path);
      }
    });

    test(
      'wallet history and top-up routes preserve their queries through sign in',
      () {
        for (final path in [
          '/member-center/wallet?topup=pending',
          '/member-center/wallet/top-up?amount=20&purchase=order',
          '/member-center/wallet/top-up/bank-transfer?amount=20&bank-account-id=bank',
          '/member-center/wallet/top-up/submitted?purchase=order',
        ]) {
          final redirect = authRedirect(
            session: const SignedOut(),
            location: Uri.parse(path),
          );
          expect(Uri.parse(redirect!).path, '/login');
          expect(Uri.parse(redirect).queryParameters['from'], path);
          expect(
            authRedirect(
              session: const SignedIn('token'),
              location: Uri.parse(redirect),
            ),
            path,
          );
        }
      },
    );

    test('signed out on a protected path goes to /login?from=', () {
      final to = _redirect(const SignedOut(), '/secret/orders?tab=2')!;
      final uri = Uri.parse(to);
      expect(uri.path, '/login');
      expect(uri.queryParameters['from'], '/secret/orders?tab=2');
      expect(_redirect(const SignedOut(), '/secret'), isNotNull);
    });

    test('public paths stay reachable signed out', () {
      for (final path in ['/', '/me', '/cart', '/login', '/secretive']) {
        expect(_redirect(const SignedOut(), path), isNull, reason: path);
      }
    });

    test('signed in on /login or /register goes to /me', () {
      const signedIn = SignedIn('t');
      expect(_redirect(signedIn, '/login'), '/me');
      expect(_redirect(signedIn, '/register'), '/me');
      expect(_redirect(signedIn, '/me'), isNull);
      expect(_redirect(signedIn, '/secret'), isNull);
    });

    test('after sign-in the original location is restored', () {
      final from = Uri.encodeQueryComponent('/secret/orders?tab=2');
      expect(
        _redirect(const SignedIn('t'), '/login?from=$from'),
        '/secret/orders?tab=2',
      );
    });

    test('an external or malformed from is rejected', () {
      const signedIn = SignedIn('t');
      for (final bad in [
        'https://evil.example/x',
        '//evil.example/x',
        'javascript:alert(1)',
        r'/\evil.example',
        'relative/path',
        '/login',
        '/register?x=1',
        '/ok\nbad',
        '',
      ]) {
        final from = Uri.encodeQueryComponent(bad);
        expect(
          _redirect(signedIn, '/login?from=$from'),
          '/me',
          reason: 'from=$bad',
        );
      }
    });
  });

  group('safeFromPath', () {
    test('keeps in-app paths with queries', () {
      expect(safeFromPath('/product/1?sku=2'), '/product/1?sku=2');
      expect(safeFromPath('/'), '/');
    });
    test('drops everything else', () {
      expect(safeFromPath(null), isNull);
      expect(safeFromPath('http://a.b'), isNull);
      expect(safeFromPath('//a.b'), isNull);
    });
  });

  group('GoRouter wiring (refreshListenable)', () {
    late ProviderContainer container;
    late GoRouter router;

    Future<void> pumpRouter(
      WidgetTester tester, {
      String? token,
      Completer<String?>? slowRead,
    }) async {
      final store = memorySessionStore(token: token);
      if (slowRead != null) {
        // Keychain read still in flight: the session stays SessionLoading.
        when(store.read).thenAnswer((_) => slowRead.future);
      }
      container = ProviderContainer(
        overrides: [sessionStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      Widget page(String name) => Text(name, textDirection: TextDirection.ltr);
      router = GoRouter(
        initialLocation: '/secret',
        refreshListenable: container.read(sessionListenableProvider),
        redirect: (context, state) => authRedirect(
          session: container.read(sessionProvider),
          location: state.uri,
          protectedPrefixes: _protected,
        ),
        routes: [
          GoRoute(path: '/me', builder: (_, _) => page('me')),
          GoRoute(path: '/login', builder: (_, _) => page('login')),
          GoRoute(path: '/secret', builder: (_, _) => page('secret')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    }

    Uri location() => router.routerDelegate.currentConfiguration.uri;

    testWidgets('loading keeps the page, then signed out gates it', (
      tester,
    ) async {
      final slowRead = Completer<String?>();
      await pumpRouter(tester, slowRead: slowRead);
      // The stored token is still being read: no redirect yet (no flash).
      expect(container.read(sessionProvider), isA<SessionLoading>());
      expect(find.text('secret'), findsOneWidget);

      slowRead.complete(null);
      await container.read(sessionProvider.notifier).ready;
      await tester.pumpAndSettle();
      expect(find.text('login'), findsOneWidget);
      expect(location().queryParameters['from'], '/secret');
    });

    testWidgets('a stored session keeps the protected page', (tester) async {
      await pumpRouter(tester, token: 'stored');
      await container.read(sessionProvider.notifier).ready;
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);
    });

    testWidgets('signing in leaves /login for the original location', (
      tester,
    ) async {
      await pumpRouter(tester);
      await container.read(sessionProvider.notifier).ready;
      await tester.pumpAndSettle();
      expect(find.text('login'), findsOneWidget);

      await container.read(sessionProvider.notifier).signIn('token');
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);
      expect(location().toString(), '/secret');
    });

    testWidgets('a 401 (session cleared) sends a protected page to login', (
      tester,
    ) async {
      await pumpRouter(tester, token: 'stored');
      await container.read(sessionProvider.notifier).ready;
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsOneWidget);

      await container.read(sessionProvider.notifier).signOut();
      await tester.pumpAndSettle();
      expect(find.text('login'), findsOneWidget);
      expect(location().queryParameters['from'], '/secret');
    });
  });
}
