import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_error_mapper.dart';

const authTokenResponseHeader = 'set-auth-token';

/// Sends `Authorization: Bearer <token>`, keeps the token the server issues in
/// `set-auth-token` on auth responses, and ends the session on 401.
///
/// 403 is passed through untouched (and never retried).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.readToken,
    required this.saveToken,
    required this.onUnauthorized,
  });

  final Future<String?> Function() readToken;
  final Future<void> Function(String token) saveToken;

  /// Called on 401 with the token that request carried (null if none).
  final Future<void> Function(String? sentToken) onUnauthorized;

  static const _bearer = 'Bearer ';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // An explicit Authorization header (one-off call) wins.
    if (!options.headers.containsKey('Authorization')) {
      final token = await readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = '$_bearer$token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    await _captureToken(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    if (response != null) {
      // Better Auth may also set the header on non-2xx auth steps; only a
      // complete session matters, so capture on any auth response.
      await _captureToken(response);
      if (response.statusCode == 401) {
        final sent = err.requestOptions.headers['Authorization'];
        final token = sent is String && sent.startsWith(_bearer)
            ? sent.substring(_bearer.length)
            : null;
        await onUnauthorized(token);
      }
    }
    handler.next(err);
  }

  Future<void> _captureToken(Response<dynamic> response) async {
    if (!response.requestOptions.path.contains('/api/auth/')) return;
    final token = response.headers.value(authTokenResponseHeader);
    if (token != null && token.isNotEmpty) await saveToken(token);
  }
}

/// `Accept-Language` from the app locale (zh -> cn, see `apiCodeFor`).
///
/// The API does not read this header today: localized endpoints take a
/// `locale` query parameter (see `apiLocaleCodeProvider`). It is sent so the
/// server can adopt it without an app release.
class LocaleInterceptor extends Interceptor {
  LocaleInterceptor(this.readApiLocale);

  final String Function() readApiLocale;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('Accept-Language', readApiLocale);
    handler.next(options);
  }
}

/// Debug builds only: `GET /api/x -> 200 (84 ms) req_abc`. Logs the method,
/// path (no query string), status, duration and request id. Never headers,
/// bodies or tokens.
class DebugLogInterceptor extends Interceptor {
  DebugLogInterceptor({void Function(String line)? sink, bool? enabled})
    : _sink = sink ?? debugPrint,
      _enabled = enabled ?? kDebugMode;

  final void Function(String line) _sink;
  final bool _enabled;

  static const _startKey = 'log.start';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_enabled) options.extra[_startKey] = Stopwatch()..start();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(
      response.requestOptions,
      response.statusCode,
      response.headers,
      response.data,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    _log(
      err.requestOptions,
      response?.statusCode,
      response?.headers,
      response?.data,
      failure: response == null ? err.type.name : null,
    );
    handler.next(err);
  }

  void _log(
    RequestOptions options,
    int? status,
    Headers? headers,
    Object? body, {
    String? failure,
  }) {
    if (!_enabled) return;
    final watch = options.extra[_startKey];
    final ms = watch is Stopwatch ? watch.elapsedMilliseconds : null;
    final requestId =
        headers?.value(requestIdHeader) ??
        (body is Map && body['requestId'] is String
            ? body['requestId'] as String
            : null);
    _sink(
      '${options.method} ${options.uri.path} -> ${failure ?? status}'
      '${ms == null ? '' : ' ($ms ms)'}'
      '${requestId == null ? '' : ' $requestId'}',
    );
  }
}

/// Last in the chain: replaces the error of every failed call with its mapped
/// `ApiFailure` (kept in `DioException.error`), so callers and
/// `guardApi` see one consistent type.
class ApiErrorInterceptor extends Interceptor {
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    final body = response?.data;
    if (response != null &&
        body is ResponseBody &&
        Transformer.isJsonMimeType(
          response.headers.value(Headers.contentTypeHeader),
        )) {
      // Generated file downloads stream the body even for JSON errors.
      try {
        response.data = jsonDecode(await utf8.decoder.bind(body.stream).join());
      } on Exception {
        // Still map the HTTP status if the error body cannot be read.
      }
    }
    handler.next(err.copyWith(error: mapDioException(err)));
  }
}
