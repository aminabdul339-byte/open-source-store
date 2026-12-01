@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';

import '../../support/fakes.dart';

/// Smoke tests only ever talk to the local API, whatever `ENV` says.
const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: 'http://127.0.0.1:8787',
  siteOrigin: 'http://127.0.0.1:8787',
);

/// Registers a throwaway account on the LOCAL API, reads the verification
/// email from `/api/dev/mailbox`, signs in, loads `/api/me`, signs out.
///
///     # repo root: npm run dev:api
///     API_SMOKE=1 fvm flutter test test/features/auth/live_auth_smoke_test.dart
///
/// The site origin equals the API origin locally.
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';

  test('register, not verified, verify, sign in, me, sign out', () async {
    final container = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(_local),
        sessionStoreProvider.overrideWithValue(memorySessionStore()),
        apiLocaleCodeProvider.overrideWithValue('en'),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionProvider.notifier).ready;
    final repo = container.read(authRepositoryProvider);
    final email =
        'm0_live_${DateTime.now().millisecondsSinceEpoch}@example.com';
    const password = 'Passw0rd!live1';

    expect(
      await repo.signUp('Live Tester', email, password),
      SignUpResult.verificationRequired,
    );
    expect(await repo.signIn(email, password), SignInResult.emailNotVerified);
    await expectLater(
      repo.signIn(email, 'wrong-password-1'),
      throwsA(isA<UnauthorizedFailure>()),
    );

    // Verify through the dev mailbox (non-production API only).
    final plain = Dio(BaseOptions(baseUrl: _local.apiBaseUrl));
    final box = await plain.get<Map<String, Object?>>(
      '/api/dev/mailbox',
      queryParameters: {'email': email},
    );
    final mails = (box.data!['data']! as List).cast<Map<String, Object?>>();
    final url = mails
        .map((m) => m['url']! as String)
        .firstWhere(
          (u) => u.contains(
            'callbackURL=${Uri.encodeComponent(repo.verifiedCallbackUrl)}',
          ),
        );
    final verify = await plain.get<Object?>(
      url,
      options: Options(
        followRedirects: false,
        validateStatus: (s) => s != null && s < 400,
      ),
    );
    expect(verify.statusCode, 302);

    expect(await repo.signIn(email, password), SignInResult.signedIn);
    expect(container.read(sessionProvider), isA<SignedIn>());
    final me = await repo.fetchMe();
    expect(me.email, email);
    expect(me.name, 'Live Tester');
    debugPrint('live auth ok: member ${me.memberCode}');

    await repo.requestPasswordReset(email);
    final reset = jsonEncode(
      (await plain.get<Map<String, Object?>>(
        '/api/dev/mailbox',
        queryParameters: {'email': email},
      )).data!['data'],
    );
    expect(reset, contains('reset-password'));

    await repo.signOut();
    expect(container.read(sessionProvider), isA<SignedOut>());
    await expectLater(repo.fetchMe(), throwsA(isA<UnauthorizedFailure>()));
  }, skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`');
}
