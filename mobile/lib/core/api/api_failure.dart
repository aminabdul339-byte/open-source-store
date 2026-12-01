import 'package:easy_localization/easy_localization.dart';

const serviceUnavailableKey =
    'The service is temporarily unavailable Please try again';

/// Every way an API call can fail, as one closed set the UI can switch over.
///
/// Created by [mapDioException] / [mapApiError]; features never see
/// `DioException`.
sealed class ApiFailure implements Exception {
  const ApiFailure({this.requestId, this.serverMessage});

  /// Server request id (`requestId` in the body / `x-request-id` header) for
  /// logs and the "copy error id" action.
  final String? requestId;

  /// Raw server text for error classification. Use [message] or
  /// [messageWithFallback] for customer-facing copy.
  final String? serverMessage;

  /// English source key of the generic fallback text (see assets/l10n).
  String get fallbackKey;

  /// Safe, localized text to show the customer.
  String get message {
    // l10n-keys: "Something went wrong", "Your session has expired, please sign in again", "Network error, check your connection and try again", "The request timed out, please try again"
    return messageWithFallback(fallbackKey.tr());
  }

  /// Uses a screen-specific fallback when the failure carries no message.
  /// Service failures always use the generic service-unavailable copy.
  String messageWithFallback(String fallback) {
    if (this case ServerFailure(:final statusCode, :final code)
        when statusCode != null
            ? statusCode >= 500
            : code == null || code.isEmpty) {
      // l10n-keys: "The service is temporarily unavailable Please try again"
      return serviceUnavailableKey.tr();
    }
    final server = serverMessage;
    return server != null && server.isNotEmpty ? server : fallback;
  }

  @override
  String toString() => '$runtimeType(requestId: $requestId)';
}

/// Business error `{ error: { code, message, details }, requestId }` (any
/// non-401 status, including 403 which must not be retried).
final class ServerFailure extends ApiFailure {
  const ServerFailure({
    required this.statusCode,
    required this.code,
    this.details,
    super.serverMessage,
    super.requestId,
  });

  final int? statusCode;
  final String? code;
  final Object? details;

  @override
  String get fallbackKey => 'Something went wrong';

  bool get isForbidden => statusCode == 403;

  @override
  String toString() =>
      'ServerFailure($statusCode $code, requestId: $requestId)';
}

/// 401: no valid session. The auth interceptor has already cleared it. Sign-in
/// endpoints also answer 401 for wrong credentials; then [serverMessage] and
/// [code] carry the reason.
final class UnauthorizedFailure extends ApiFailure {
  const UnauthorizedFailure({this.code, super.serverMessage, super.requestId});

  final String? code;

  @override
  String get fallbackKey => 'Your session has expired, please sign in again';
}

/// No connection, DNS / TLS failure, connection refused.
final class NetworkFailure extends ApiFailure {
  const NetworkFailure({super.requestId});

  @override
  String get fallbackKey =>
      'Network error, check your connection and try again';
}

final class TimeoutFailure extends ApiFailure {
  const TimeoutFailure({super.requestId});

  @override
  String get fallbackKey => 'The request timed out, please try again';
}

/// The caller cancelled the request; show nothing.
final class CancelledFailure extends ApiFailure {
  const CancelledFailure();

  @override
  String get fallbackKey => 'Something went wrong';
}

/// Anything else: bad response shape, JSON decoding errors, bugs.
final class UnknownFailure extends ApiFailure {
  const UnknownFailure({this.cause, super.requestId});

  final Object? cause;

  @override
  String get fallbackKey => 'Something went wrong';

  @override
  String toString() => 'UnknownFailure(${cause.runtimeType})';
}
