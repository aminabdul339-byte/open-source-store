import 'dart:io';

import 'package:dio/dio.dart';

import 'api_failure.dart';

const requestIdHeader = 'x-request-id';

/// Maps any thrown object to an [ApiFailure]. The single place that knows how
/// the API reports errors.
ApiFailure mapApiError(Object error) {
  if (error is ApiFailure) return error;
  if (error is DioException) return mapDioException(error);
  return UnknownFailure(cause: error);
}

ApiFailure mapDioException(DioException e) {
  final existing = e.error;
  if (existing is ApiFailure) return existing;

  switch (e.type) {
    case DioExceptionType.cancel:
      return const CancelledFailure();
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return const NetworkFailure();
    case DioExceptionType.badResponse:
      return mapErrorResponse(e.response);
    case DioExceptionType.unknown:
      final cause = e.error;
      if (cause is SocketException ||
          cause is HandshakeException ||
          cause is TlsException ||
          cause is HttpException) {
        return const NetworkFailure();
      }
      return UnknownFailure(cause: cause ?? e);
  }
}

/// Maps a non-2xx response. Understands the business envelope
/// `{ error: { code, message, details }, requestId }` and Better Auth's native
/// `{ code, message }`; any other body (HTML from a proxy, empty) still gives
/// a failure carrying the status code.
ApiFailure mapErrorResponse(Response<dynamic>? response) {
  final status = response?.statusCode;
  final body = response?.data;

  String? code;
  String? message;
  Object? details;
  String? requestId = response?.headers.value(requestIdHeader);

  if (body is Map) {
    final inner = body['error'];
    final source = inner is Map ? inner : body;
    code = _string(source['code']);
    message = _string(source['message']);
    details = inner is Map ? inner['details'] : null;
    requestId = _string(body['requestId']) ?? requestId;
  }

  if (status == 401) {
    return UnauthorizedFailure(
      code: code,
      serverMessage: message,
      requestId: requestId,
    );
  }
  return ServerFailure(
    statusCode: status,
    code: code,
    serverMessage: message,
    details: details,
    requestId: requestId,
  );
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

/// Runs a generated client call and throws only [ApiFailure]s.
///
///     final cart = (await guardApi(() => api.cart.getCart())).data;
Future<T> guardApi<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on Object catch (error) {
    throw mapApiError(error);
  }
}
