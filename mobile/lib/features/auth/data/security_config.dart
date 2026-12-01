import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';

part 'security_config.g.dart';

/// The auth actions Turnstile can protect (`turnstile.login/register/reset`
/// in `GET /api/security/public`).
enum TurnstileAction { login, register, reset }

/// `GET /api/security/public`, reduced to what the auth screens need.
class SecurityConfig {
  const SecurityConfig({
    this.googleEnabled = false,
    this.turnstileEnabled = false,
    this.siteKey = '',
    this.turnstileActions = const {},
  });

  final bool googleEnabled;
  final bool turnstileEnabled;
  final String siteKey;
  final Set<TurnstileAction> turnstileActions;

  /// The server will demand a Turnstile token for [action].
  bool requires(TurnstileAction action) =>
      turnstileEnabled && turnstileActions.contains(action);

  /// The widget can be shown for [action] (required and a site key exists).
  bool showsWidget(TurnstileAction action) =>
      requires(action) && siteKey.isNotEmpty;

  /// Required but the server sent no site key: the check can never pass.
  bool misconfigured(TurnstileAction action) =>
      requires(action) && siteKey.isEmpty;
}

/// Loaded once and kept; a failure is kept too and retried explicitly with
/// [SecurityRetry.retrySecurityIfFailed] / `ref.invalidate`.
@Riverpod(keepAlive: true, retry: noRetry)
Future<SecurityConfig> securityConfig(Ref ref) async {
  final response = await guardApi(
    () => ref.read(apiProvider).publicConfig.getPublicSecurity(),
  );
  final security = response.data;
  final turnstile = security.turnstile;
  return SecurityConfig(
    googleEnabled: security.google.enabled,
    turnstileEnabled: turnstile.enabled,
    siteKey: turnstile.siteKey,
    turnstileActions: {
      if (turnstile.login) TurnstileAction.login,
      if (turnstile.register) TurnstileAction.register,
      if (turnstile.reset) TurnstileAction.reset,
    },
  );
}

extension SecurityRetry on WidgetRef {
  /// Reloads the config if the last attempt failed (call when an auth screen
  /// opens, so reopening it retries after being offline).
  void retrySecurityIfFailed() {
    if (read(securityConfigProvider).hasError) {
      invalidate(securityConfigProvider);
    }
  }
}
