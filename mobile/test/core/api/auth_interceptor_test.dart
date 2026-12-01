import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/api/interceptors.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';

import '../../support/fake_adapter.dart';
import '../../support/fakes.dart';

Future<ProviderContainer> _container({
  required FakeHttpClientAdapter adapter,
  required MockSessionStore store,
}) async {
  final container = ProviderContainer(
    overrides: [
      sessionStoreProvider.overrideWithValue(store),
      apiLocaleCodeProvider.overrideWithValue('en'),
    ],
  );
  addTearDown(container.dispose);
  container.read(dioProvider).httpClientAdapter = adapter;
  await container.read(sessionProvider.notifier).ready;
  return container;
}

void main() {
  late FakeHttpClientAdapter adapter;

  setUp(() => adapter = FakeHttpClientAdapter());

  group('AuthInterceptor wiring (dioProvider)', () {
    test('adds a Bearer header when a token is stored', () async {
      final container = await _container(
        adapter: adapter,
        store: memorySessionStore(token: 'signed.token'),
      );
      await container.read(dioProvider).get<Object?>('/api/me');
      expect(adapter.last.headers['Authorization'], 'Bearer signed.token');
    });

    test('sends no Authorization header when signed out', () async {
      final container = await _container(
        adapter: adapter,
        store: memorySessionStore(),
      );
      await container.read(dioProvider).get<Object?>('/api/security/public');
      expect(adapter.last.headers.containsKey('Authorization'), isFalse);
    });

    test('saves the token from set-auth-token on auth responses', () async {
      final store = memorySessionStore();
      final container = await _container(adapter: adapter, store: store);
      adapter.enqueue(
        FakeReply.json(
          {'token': 'raw-body-token'},
          headers: {'set-auth-token': 'signed.from.header'},
        ),
      );

      await container
          .read(dioProvider)
          .post<Object?>('/api/auth/sign-in/email');

      final state = container.read(sessionProvider);
      expect(state, isA<SignedIn>());
      expect((state as SignedIn).token, 'signed.from.header');
      expect(await store.read(), 'signed.from.header');

      // The new token is used from the next request on.
      await container.read(dioProvider).get<Object?>('/api/me');
      expect(
        adapter.last.headers['Authorization'],
        'Bearer signed.from.header',
      );
    });

    test('ignores set-auth-token outside auth endpoints', () async {
      final container = await _container(
        adapter: adapter,
        store: memorySessionStore(),
      );
      adapter.enqueue(
        FakeReply.json(
          {'data': 1, 'requestId': 'r'},
          headers: {'set-auth-token': 'x'},
        ),
      );
      await container.read(dioProvider).get<Object?>('/api/me');
      expect(container.read(sessionProvider), isA<SignedOut>());
    });

    test('401 with a stored token clears the session', () async {
      final store = memorySessionStore(token: 'old');
      final container = await _container(adapter: adapter, store: store);
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'UNAUTHENTICATED', 'message': 'Please sign in.'},
          'requestId': 'req_1',
        }, status: 401),
      );

      await expectLater(
        container.read(dioProvider).get<Object?>('/api/me'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<UnauthorizedFailure>(),
          ),
        ),
      );

      expect(container.read(sessionProvider), isA<SignedOut>());
      expect(await store.read(), isNull);
    });

    test(
      '401 without a token (wrong password) keeps state and reports it',
      () async {
        final container = await _container(
          adapter: adapter,
          store: memorySessionStore(),
        );
        adapter.enqueue(
          FakeReply.json({
            'code': 'INVALID_EMAIL_OR_PASSWORD',
            'message': 'Invalid email or password',
          }, status: 401),
        );
        await expectLater(
          container.read(dioProvider).post<Object?>('/api/auth/sign-in/email'),
          throwsA(isA<DioException>()),
        );
        expect(container.read(sessionProvider), isA<SignedOut>());
      },
    );

    test(
      'a late 401 from a previous session does not sign out the new one',
      () async {
        final store = memorySessionStore(token: 'old');
        final container = await _container(adapter: adapter, store: store);
        final session = container.read(sessionProvider.notifier);
        final dio = container.read(dioProvider);

        // The request carries `old`; while it is in flight the user signs in again.
        adapter.enqueue(
          FakeReply.json(
            {
              'error': {'code': 'X', 'message': 'm'},
              'requestId': 'r',
            },
            status: 401,
            delay: const Duration(milliseconds: 50),
          ),
        );
        final inFlight = dio.get<Object?>('/api/me');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await session.signIn('new');
        await expectLater(inFlight, throwsA(isA<DioException>()));

        expect(await session.currentToken(), 'new');
      },
    );

    test('403 does not touch the session', () async {
      final container = await _container(
        adapter: adapter,
        store: memorySessionStore(token: 'tok'),
      );
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'FORBIDDEN', 'message': 'No access.'},
          'requestId': 'r',
        }, status: 403),
      );
      await expectLater(
        container.read(dioProvider).get<Object?>('/api/me'),
        throwsA(isA<DioException>()),
      );
      expect(container.read(sessionProvider), isA<SignedIn>());
      expect(adapter.requests, hasLength(1));
    });
  });

  group('AuthInterceptor (unit)', () {
    test('an explicit Authorization header wins', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(
            readToken: () async => 'stored',
            saveToken: (_) async {},
            onUnauthorized: (_) async {},
          ),
        );
      await dio.get<Object?>(
        '/api/x',
        options: Options(headers: {'Authorization': 'Bearer explicit'}),
      );
      expect(adapter.last.headers['Authorization'], 'Bearer explicit');
    });
  });
}
