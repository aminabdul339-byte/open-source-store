import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jiyun_app_client/core/ui/toaster.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/auth/widgets/turnstile_field.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const turnstileOn = SecurityConfig(
  turnstileEnabled: true,
  siteKey: '1x00000000000000000000AA',
  turnstileActions: {
    TurnstileAction.login,
    TurnstileAction.register,
    TurnstileAction.reset,
  },
);

/// Stands in for the WebView: a button that "solves" the challenge.
class FakeTurnstile {
  int resets = 0;
  int builds = 0;

  Widget build(TurnstileViewConfig config) {
    builds++;
    config.controller.bind(() {
      resets++;
      config.onToken(null);
    });
    return TextButton(
      key: const Key('fake-turnstile'),
      onPressed: () => config.onToken('ts-token'),
      child: const Text('solve'),
    );
  }
}

class AuthHarness {
  AuthHarness({this.security = const SecurityConfig()})
    : repo = MockAuthRepository(),
      toaster = RecordingToaster(),
      turnstile = FakeTurnstile();

  final MockAuthRepository repo;
  final RecordingToaster toaster;
  final FakeTurnstile turnstile;
  final SecurityConfig security;

  Widget app(Widget page, {String locale = 'en'}) => ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      securityConfigProvider.overrideWith((ref) async => security),
      toasterProvider.overrideWithValue(toaster),
      turnstileViewBuilderProvider.overrideWithValue(turnstile.build),
    ],
    child: testApp(page, locale: locale),
  );
}
