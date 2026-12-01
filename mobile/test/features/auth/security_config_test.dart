import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';

import '../../support/fake_adapter.dart';
import '../../support/fakes.dart';

Map<String, Object?> _security({
  bool turnstile = true,
  String siteKey = 'site-key',
  bool login = true,
  bool register = true,
  bool reset = false,
  bool google = false,
}) => {
  'data': {
    'customerAi': true,
    'google': {'enabled': google},
    'turnstile': {
      'enabled': turnstile,
      'siteKey': siteKey,
      'login': login,
      'register': register,
      'reset': reset,
    },
  },
  'requestId': 'req_1',
};

ProviderContainer _container(FakeHttpClientAdapter adapter) {
  final container = ProviderContainer(
    overrides: [
      sessionStoreProvider.overrideWithValue(memorySessionStore()),
      apiLocaleCodeProvider.overrideWithValue('en'),
    ],
  );
  addTearDown(container.dispose);
  container.read(dioProvider).httpClientAdapter = adapter;
  return container;
}

void main() {
  test('maps GET /api/security/public', () async {
    final adapter = FakeHttpClientAdapter()
      ..enqueue(FakeReply.json(_security(google: true)));
    final container = _container(adapter);

    final config = await container.read(securityConfigProvider.future);

    expect(adapter.last.path, '/api/security/public');
    expect(config.googleEnabled, isTrue);
    expect(config.siteKey, 'site-key');
    expect(config.requires(TurnstileAction.login), isTrue);
    expect(config.requires(TurnstileAction.register), isTrue);
    expect(config.requires(TurnstileAction.reset), isFalse);
    expect(config.showsWidget(TurnstileAction.login), isTrue);
    expect(config.showsWidget(TurnstileAction.reset), isFalse);
  });

  test('loads once and is cached', () async {
    final adapter = FakeHttpClientAdapter()
      ..enqueue(FakeReply.json(_security()));
    final container = _container(adapter);
    await container.read(securityConfigProvider.future);
    await container.read(securityConfigProvider.future);
    expect(adapter.requests, hasLength(1));
  });

  test('Turnstile off means nothing is required', () async {
    final adapter = FakeHttpClientAdapter()
      ..enqueue(FakeReply.json(_security(turnstile: false, siteKey: '')));
    final config = await _container(adapter)
        .read(securityConfigProvider.future);
    for (final action in TurnstileAction.values) {
      expect(config.requires(action), isFalse);
      expect(config.showsWidget(action), isFalse);
    }
  });

  test('required but no site key is misconfigured, never shown', () async {
    final adapter = FakeHttpClientAdapter()
      ..enqueue(FakeReply.json(_security(siteKey: '')));
    final config = await _container(adapter)
        .read(securityConfigProvider.future);
    expect(config.misconfigured(TurnstileAction.login), isTrue);
    expect(config.showsWidget(TurnstileAction.login), isFalse);
  });

  test('a failure is kept, and can be retried by invalidating', () async {
    final adapter = FakeHttpClientAdapter()
      ..enqueue(FakeReply.fail(DioExceptionType.connectionError))
      ..enqueue(FakeReply.json(_security()));
    final container = _container(adapter);

    await expectLater(
      container.read(securityConfigProvider.future),
      throwsA(isA<NetworkFailure>()),
    );
    expect(container.read(securityConfigProvider).hasError, isTrue);

    container.invalidate(securityConfigProvider);
    final config = await container.read(securityConfigProvider.future);
    expect(config.siteKey, 'site-key');
    expect(adapter.requests, hasLength(2));
  });
}
