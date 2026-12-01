import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/env.dart';
import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';

part 'auth_repository.g.dart';

/// Site origin that links in server-sent emails point to (from the resolved
/// environment).
/// A provider so tests can pin it.
@Riverpod(keepAlive: true)
String siteOrigin(Ref ref) => ref.watch(appEnvironmentProvider).siteOrigin;

/// Header carrying the Turnstile token (`server/auth.ts` hook).
const turnstileHeader = 'X-Turnstile-Token';

/// What Better Auth answers with when the email address is not verified yet
/// (HTTP 403, `{ code: 'EMAIL_NOT_VERIFIED', message: 'Email not verified' }`).
const emailNotVerifiedCode = 'EMAIL_NOT_VERIFIED';

/// Same fallback as the website's login page.
final _emailNotVerifiedMessage = RegExp(
  r'email (?:is )?not verified|verify your email',
  caseSensitive: false,
);

bool isEmailNotVerified(ApiFailure failure) =>
    failure is ServerFailure &&
    (failure.code == emailNotVerifiedCode ||
        _emailNotVerifiedMessage.hasMatch(failure.serverMessage ?? ''));

enum SignInResult {
  /// A session token was issued and is now in `sessionProvider`.
  signedIn,

  /// The server refused because the email is not verified (it has just sent a
  /// new verification email).
  emailNotVerified,

  /// 200 without a session (for example a two-step verification redirect,
  /// which the app does not support).
  incomplete,
}

enum SignUpResult {
  /// Account created; the customer must open the verification email.
  verificationRequired,

  /// The server returned a session for a verified account.
  signedIn,
}

/// Better Auth `user` object, reduced to what the app reads.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.emailVerified,
  });

  factory AuthUser.fromJson(Map<Object?, Object?> json) => AuthUser(
    id: json['id'] is String ? json['id']! as String : '',
    email: json['email'] is String ? json['email']! as String : '',
    name: json['name'] is String ? json['name']! as String : '',
    emailVerified: json['emailVerified'] == true,
  );

  final String id;
  final String email;
  final String name;
  final bool emailVerified;
}

/// Better Auth endpoints (email + password only, no two-step verification).
///
/// Uses `dioProvider` directly: these endpoints answer in Better Auth's native
/// shape (no `{ data, requestId }` envelope) and the generated models for them
/// are stricter than the server's real responses. Every method throws only
/// [ApiFailure]s.
class AuthRepository {
  AuthRepository({
    required this._dio,
    required this._api,
    required this._session,
    required this._readSession,
    required String siteOrigin,
  }) : _siteOrigin = siteOrigin.endsWith('/')
           ? siteOrigin.substring(0, siteOrigin.length - 1)
           : siteOrigin;

  final Dio _dio;
  final Api _api;
  final Session _session;
  final SessionState Function() _readSession;
  final String _siteOrigin;

  /// Website path opened by the verification link (`/login?verified=1`).
  String get verifiedCallbackUrl => '$_siteOrigin/login?verified=1';

  /// Website path the password-reset link redirects to, with `?token=`.
  String get resetPasswordUrl => '$_siteOrigin/auth/reset-password';

  Options _turnstile(String? token) => Options(
    headers: {if (token != null && token.isNotEmpty) turnstileHeader: token},
  );

  Future<Map<Object?, Object?>> _post(
    String path,
    Map<String, Object?> body, {
    String? turnstileToken,
  }) async {
    final response = await guardApi(
      () => _dio.post<Object?>(
        path,
        data: body,
        options: _turnstile(turnstileToken),
      ),
    );
    final data = response.data;
    return data is Map ? data.cast<Object?, Object?>() : const {};
  }

  /// `POST /api/auth/sign-in/email`. On success the auth interceptor has
  /// already stored the signed `set-auth-token` (see `AuthInterceptor`).
  Future<SignInResult> signIn(
    String email,
    String password, {
    String? turnstileToken,
  }) async {
    final Map<Object?, Object?> body;
    try {
      body = await _post('/api/auth/sign-in/email', {
        'email': email,
        'password': password,
      }, turnstileToken: turnstileToken);
    } on ApiFailure catch (failure) {
      if (isEmailNotVerified(failure)) return SignInResult.emailNotVerified;
      rethrow;
    }
    if (body['twoFactorRedirect'] == true) return SignInResult.incomplete;
    final user = body['user'];
    if (user is Map && user['emailVerified'] == false) {
      // Not expected (the server refuses first), but never keep such a session.
      await _session.signOut();
      return SignInResult.emailNotVerified;
    }
    return _readSession() is SignedIn
        ? SignInResult.signedIn
        : SignInResult.incomplete;
  }

  /// `POST /api/auth/sign-up/email`. The verification email links back to
  /// `/login?verified=1` on the site.
  Future<SignUpResult> signUp(
    String name,
    String email,
    String password, {
    String? turnstileToken,
  }) async {
    final body = await _post('/api/auth/sign-up/email', {
      'name': name,
      'email': email,
      'password': password,
      'callbackURL': verifiedCallbackUrl,
    }, turnstileToken: turnstileToken);
    final user = body['user'];
    final verified = user is Map && AuthUser.fromJson(user).emailVerified;
    return verified && _readSession() is SignedIn
        ? SignUpResult.signedIn
        : SignUpResult.verificationRequired;
  }

  /// `POST /api/auth/send-verification-email`.
  Future<void> sendVerificationEmail(String email) async {
    await _post('/api/auth/send-verification-email', {
      'email': email,
      'callbackURL': verifiedCallbackUrl,
    });
  }

  /// `POST /api/auth/request-password-reset`. Answers the same whether or not
  /// the email exists.
  Future<void> requestPasswordReset(
    String email, {
    String? turnstileToken,
  }) async {
    await _post('/api/auth/request-password-reset', {
      'email': email,
      'redirectTo': resetPasswordUrl,
    }, turnstileToken: turnstileToken);
  }

  /// `POST /api/auth/reset-password` with the one-time email [token] (not a
  /// session token). Never log it.
  Future<void> resetPassword(String token, String newPassword) async {
    await _post('/api/auth/reset-password', {
      'token': token,
      'newPassword': newPassword,
    });
  }

  /// Signs out on the server, then clears the local session no matter how
  /// the call went (offline, 401, 5xx).
  Future<void> signOut() async {
    try {
      await _post('/api/auth/sign-out', const {});
    } on ApiFailure {
      // The local session is cleared below regardless.
    } finally {
      await _session.signOut();
    }
  }

  /// `GET /api/me` (business envelope, generated client).
  Future<Me> fetchMe() async =>
      (await guardApi(() => _api.account.getMe())).data;
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepository(
  dio: ref.watch(dioProvider),
  api: ref.watch(apiProvider),
  session: ref.watch(sessionProvider.notifier),
  siteOrigin: ref.watch(siteOriginProvider),
  readSession: () => ref.read(sessionProvider),
);
