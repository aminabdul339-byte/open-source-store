@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/core/api/api_error_mapper.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/gen/auth/models/auth_sign_in_email_request.dart';

import '../../support/fakes.dart';

/// Smoke tests only ever talk to the local API, whatever `ENV` says.
const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: 'http://127.0.0.1:8787',
  siteOrigin: 'http://127.0.0.1:8787',
);

/// Talks to a real local API Worker, so it is skipped unless asked for:
///
///     # terminal 1 (repo root): npm run dev:api
///     API_SMOKE=1 fvm flutter test test/core/api/live_api_smoke_test.dart
///
/// Needs no account: it only reads public config and checks error mapping.
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(_local),
        sessionStoreProvider.overrideWithValue(memorySessionStore()),
        apiLocaleCodeProvider.overrideWithValue('en'),
      ],
    );
    addTearDown(container.dispose);
  });

  test('GET /api/security/public through generated client + dio', () async {
    final response = await guardApi(
      () => container.read(apiProvider).publicConfig.getPublicSecurity(),
    );
    expect(response.requestId, startsWith('req_'));
    expect(response.data.turnstile, isNotNull);
    debugPrint('security/public ok: requestId=${response.requestId}');
  }, skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`');

  test(
    'unauthenticated customer endpoint maps to UnauthorizedFailure',
    () async {
      await container.read(sessionProvider.notifier).ready;
      await expectLater(
        guardApi(() => container.read(apiProvider).account.getMe()),
        throwsA(
          isA<UnauthorizedFailure>().having(
            (f) => f.requestId,
            'requestId',
            startsWith('req_'),
          ),
        ),
      );
    },
    skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`',
  );

  test('wrong password maps to a failure with the server message', () async {
    try {
      await guardApi(
        () => container
            .read(apiProvider)
            .auth
            .authSignInEmail(
              body: const AuthSignInEmailRequest(
                email: 'nobody@example.invalid',
                password: 'not-a-real-password',
              ),
            ),
      );
      fail('expected a failure');
    } on ApiFailure catch (failure) {
      debugPrint('sign-in failure: ${failure.runtimeType}');
      expect(failure.serverMessage, isNotNull);
      expect(container.read(sessionProvider), isA<SignedOut>());
    }
  }, skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`');
}
