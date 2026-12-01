import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_adapter.dart';
import '../../support/fakes.dart';

const _origin = 'https://shop.example';

class _Setup {
  _Setup(this.container, this.adapter, this.store);

  final ProviderContainer container;
  final FakeHttpClientAdapter adapter;
  final MockSessionStore store;

  AuthRepository get repo => container.read(authRepositoryProvider);
  SessionState get session => container.read(sessionProvider);
}

Future<_Setup> _setup({String? token}) async {
  final adapter = FakeHttpClientAdapter();
  final store = memorySessionStore(token: token);
  final container = ProviderContainer(
    overrides: [
      sessionStoreProvider.overrideWithValue(store),
      apiLocaleCodeProvider.overrideWithValue('en'),
      siteOriginProvider.overrideWithValue('$_origin/'),
    ],
  );
  addTearDown(container.dispose);
  container.read(dioProvider).httpClientAdapter = adapter;
  await container.read(sessionProvider.notifier).ready;
  return _Setup(container, adapter, store);
}

void main() {
  group('signIn', () {
    test('stores the signed token from set-auth-token', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json(
          {
            'redirect': false,
            'token': 'raw-body-token',
            'user': {'id': 'u1', 'emailVerified': true},
          },
          headers: {'set-auth-token': 'signed.token'},
        ),
      );

      final result = await s.repo.signIn('a@b.co', 'secret-pass');

      expect(result, SignInResult.signedIn);
      expect((s.session as SignedIn).token, 'signed.token');
      verify(() => s.store.write('signed.token')).called(1);
      expect(s.adapter.last.path, '/api/auth/sign-in/email');
      expect(s.adapter.last.data, {
        'email': 'a@b.co',
        'password': 'secret-pass',
      });
      expect(s.adapter.last.headers.containsKey('X-Turnstile-Token'), isFalse);
    });

    test('sends the Turnstile token in X-Turnstile-Token', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json(
          {
            'user': {'emailVerified': true},
          },
          headers: {'set-auth-token': 't'},
        ),
      );
      await s.repo.signIn('a@b.co', 'secret-pass', turnstileToken: 'ts-1');
      expect(s.adapter.last.headers['X-Turnstile-Token'], 'ts-1');
    });

    test('wrong password is an UnauthorizedFailure with the message', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({
          'message': 'Invalid email or password',
          'code': 'INVALID_EMAIL_OR_PASSWORD',
        }, status: 401),
      );

      await expectLater(
        s.repo.signIn('a@b.co', 'wrong-wrong'),
        throwsA(
          isA<UnauthorizedFailure>()
              .having(
                (f) => f.serverMessage,
                'message',
                'Invalid email or password',
              )
              .having((f) => f.code, 'code', 'INVALID_EMAIL_OR_PASSWORD'),
        ),
      );
      expect(s.session, isA<SignedOut>());
    });

    test('403 EMAIL_NOT_VERIFIED means emailNotVerified', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({
          'message': 'Email not verified',
          'code': 'EMAIL_NOT_VERIFIED',
        }, status: 403),
      );
      expect(
        await s.repo.signIn('a@b.co', 'secret-pass'),
        SignInResult.emailNotVerified,
      );
      expect(s.session, isA<SignedOut>());
    });

    test('recognises the website message fallback', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({'message': 'Please verify your email'}, status: 403),
      );
      expect(
        await s.repo.signIn('a@b.co', 'secret-pass'),
        SignInResult.emailNotVerified,
      );
    });

    test('other 403s are failures, not "not verified"', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'FORBIDDEN', 'message': 'Account disabled'},
        }, status: 403),
      );
      await expectLater(
        s.repo.signIn('a@b.co', 'secret-pass'),
        throwsA(isA<ServerFailure>()),
      );
    });

    test('a 200 without a token is incomplete', () async {
      final s = await _setup();
      s.adapter.enqueue(FakeReply.json({'twoFactorRedirect': true}));
      expect(
        await s.repo.signIn('a@b.co', 'secret-pass'),
        SignInResult.incomplete,
      );
      expect(s.session, isA<SignedOut>());
    });

    test('offline maps to NetworkFailure', () async {
      final s = await _setup();
      s.adapter.enqueue(FakeReply.fail(DioExceptionType.connectionError));
      await expectLater(
        s.repo.signIn('a@b.co', 'secret-pass'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('signUp', () {
    test('posts name, email, password and the site callbackURL', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({
          'token': null,
          'user': {'emailVerified': false},
        }),
      );

      final result = await s.repo.signUp(
        'Alex',
        'a@b.co',
        'secret-pass',
        turnstileToken: 'ts-2',
      );

      expect(result, SignUpResult.verificationRequired);
      expect(s.session, isA<SignedOut>());
      expect(s.adapter.last.path, '/api/auth/sign-up/email');
      expect(s.adapter.last.data, {
        'name': 'Alex',
        'email': 'a@b.co',
        'password': 'secret-pass',
        'callbackURL': '$_origin/login?verified=1',
      });
      expect(s.adapter.last.headers['X-Turnstile-Token'], 'ts-2');
    });

    test('a verified account with a session is signed in', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json(
          {
            'user': {'emailVerified': true},
          },
          headers: {'set-auth-token': 'signed'},
        ),
      );
      expect(
        await s.repo.signUp('Alex', 'a@b.co', 'secret-pass'),
        SignUpResult.signedIn,
      );
      expect(s.session, isA<SignedIn>());
    });

    test('server validation errors surface as failures', () async {
      final s = await _setup();
      s.adapter.enqueue(
        FakeReply.json({
          'message': 'User already exists',
          'code': 'USER_ALREADY_EXISTS',
        }, status: 422),
      );
      await expectLater(
        s.repo.signUp('Alex', 'a@b.co', 'secret-pass'),
        throwsA(
          isA<ServerFailure>().having(
            (f) => f.serverMessage,
            'message',
            'User already exists',
          ),
        ),
      );
    });
  });

  group('email and password reset calls', () {
    test('sendVerificationEmail body', () async {
      final s = await _setup();
      s.adapter.enqueue(FakeReply.json({'status': true}));
      await s.repo.sendVerificationEmail('a@b.co');
      expect(s.adapter.last.path, '/api/auth/send-verification-email');
      expect(s.adapter.last.data, {
        'email': 'a@b.co',
        'callbackURL': '$_origin/login?verified=1',
      });
    });

    test('requestPasswordReset redirects to the site reset page', () async {
      final s = await _setup();
      s.adapter.enqueue(FakeReply.json({'status': true, 'message': 'ok'}));
      await s.repo.requestPasswordReset('a@b.co', turnstileToken: 'ts-3');
      expect(s.adapter.last.path, '/api/auth/request-password-reset');
      expect(s.adapter.last.data, {
        'email': 'a@b.co',
        'redirectTo': '$_origin/auth/reset-password',
      });
      expect(s.adapter.last.headers['X-Turnstile-Token'], 'ts-3');
    });

    test('resetPassword body and invalid token failure', () async {
      final s = await _setup();
      s.adapter.enqueue(FakeReply.json({'status': true}));
      await s.repo.resetPassword('reset-token', 'new-secret-pass');
      expect(s.adapter.last.path, '/api/auth/reset-password');
      expect(s.adapter.last.data, {
        'token': 'reset-token',
        'newPassword': 'new-secret-pass',
      });

      s.adapter.enqueue(
        FakeReply.json({
          'message': 'Invalid token',
          'code': 'INVALID_TOKEN',
        }, status: 400),
      );
      await expectLater(
        s.repo.resetPassword('used', 'new-secret-pass'),
        throwsA(
          isA<ServerFailure>().having((f) => f.code, 'code', 'INVALID_TOKEN'),
        ),
      );
    });
  });

  group('signOut', () {
    test('calls the server with the token, then clears the session', () async {
      final s = await _setup(token: 'signed.token');
      s.adapter.enqueue(FakeReply.json({'success': true}));
      await s.repo.signOut();
      expect(s.adapter.last.path, '/api/auth/sign-out');
      expect(s.adapter.last.headers['Authorization'], 'Bearer signed.token');
      expect(s.session, isA<SignedOut>());
      verify(s.store.clear).called(1);
    });

    test('clears the session even when the server call fails', () async {
      final s = await _setup(token: 'signed.token');
      s.adapter.enqueue(FakeReply.fail(DioExceptionType.connectionError));
      await s.repo.signOut();
      expect(s.session, isA<SignedOut>());
      verify(s.store.clear).called(1);

      final s2 = await _setup(token: 'signed.token');
      s2.adapter.enqueue(FakeReply.json({'message': 'boom'}, status: 500));
      await s2.repo.signOut();
      expect(s2.session, isA<SignedOut>());
    });
  });

  group('fetchMe', () {
    test('parses the envelope', () async {
      final s = await _setup(token: 'signed.token');
      s.adapter.enqueue(
        FakeReply.json({
          'data': {
            'id': 'u1',
            'name': 'Alex Chen',
            'email': 'alex@example.com',
            'memberCode': 'HB10293',
            'phone': null,
            'country': null,
            'isAdmin': false,
            'demoMode': false,
            'preferences': null,
            'emailDeliveryConfigured': true,
            'googleSignIn': false,
          },
          'requestId': 'req_1',
        }),
      );
      final me = await s.repo.fetchMe();
      expect(me.name, 'Alex Chen');
      expect(me.email, 'alex@example.com');
      expect(s.adapter.last.path, '/api/me');
    });

    test('401 clears the session', () async {
      final s = await _setup(token: 'stale');
      s.adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'UNAUTHENTICATED', 'message': 'Please sign in.'},
          'requestId': 'req_2',
        }, status: 401),
      );
      await expectLater(s.repo.fetchMe(), throwsA(isA<UnauthorizedFailure>()));
      expect(s.session, isA<SignedOut>());
    });
  });
}
