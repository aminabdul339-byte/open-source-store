import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_error_mapper.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/interceptors.dart';

import '../../support/fake_adapter.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late Dio dio;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(ApiErrorInterceptor());
  });

  Future<ApiFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await guardApi(call);
    } on ApiFailure catch (failure) {
      return failure;
    }
    fail('expected an ApiFailure');
  }

  test(
    'business error envelope keeps status, code, message, details, id',
    () async {
      adapter.enqueue(
        FakeReply.json({
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Country is required.',
            'details': {'field': 'country'},
          },
          'requestId': 'req_abc',
        }, status: 400),
      );

      final failure = await failureOf(() => dio.get<Object?>('/api/x'));

      expect(failure, isA<ServerFailure>());
      final server = failure as ServerFailure;
      expect(server.statusCode, 400);
      expect(server.code, 'VALIDATION_ERROR');
      expect(server.serverMessage, 'Country is required.');
      expect(server.message, 'Country is required.');
      expect(server.details, {'field': 'country'});
      expect(server.requestId, 'req_abc');
    },
  );

  test('403 is a ServerFailure flagged forbidden', () async {
    adapter.enqueue(
      FakeReply.json({
        'error': {'code': 'FORBIDDEN', 'message': 'Account disabled.'},
        'requestId': 'req_1',
      }, status: 403),
    );
    final failure = await failureOf(() => dio.get<Object?>('/api/x'));
    expect(failure, isA<ServerFailure>());
    expect((failure as ServerFailure).isForbidden, isTrue);
  });

  test('401 maps to UnauthorizedFailure with the server message', () async {
    adapter.enqueue(
      FakeReply.json({
        'error': {'code': 'UNAUTHENTICATED', 'message': 'Please sign in.'},
        'requestId': 'req_401',
      }, status: 401),
    );
    final failure = await failureOf(() => dio.get<Object?>('/api/x'));
    expect(failure, isA<UnauthorizedFailure>());
    expect(failure.requestId, 'req_401');
    expect((failure as UnauthorizedFailure).code, 'UNAUTHENTICATED');
    expect(failure.message, 'Please sign in.');
  });

  test('Better Auth native error body is understood', () async {
    adapter.enqueue(
      FakeReply.json(
        {
          'code': 'INVALID_EMAIL_OR_PASSWORD',
          'message': 'Invalid email or password',
        },
        status: 401,
        headers: {'x-request-id': 'req_hdr'},
      ),
    );
    final failure = await failureOf(
      () => dio.post<Object?>('/api/auth/sign-in/email'),
    );
    expect(failure, isA<UnauthorizedFailure>());
    expect((failure as UnauthorizedFailure).code, 'INVALID_EMAIL_OR_PASSWORD');
    expect(failure.serverMessage, 'Invalid email or password');
    expect(failure.requestId, 'req_hdr');
  });

  test('timeouts map to TimeoutFailure', () async {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      adapter.enqueue(FakeReply.fail(type));
      final failure = await failureOf(() => dio.get<Object?>('/api/x'));
      expect(failure, isA<TimeoutFailure>(), reason: type.name);
    }
  });

  test('connection errors map to NetworkFailure', () async {
    adapter.enqueue(
      FakeReply.fail(
        DioExceptionType.connectionError,
        cause: const SocketException('Network is unreachable'),
      ),
    );
    expect(
      await failureOf(() => dio.get<Object?>('/api/x')),
      isA<NetworkFailure>(),
    );

    adapter.enqueue(
      FakeReply.fail(
        DioExceptionType.unknown,
        cause: const SocketException('Failed host lookup'),
      ),
    );
    expect(
      await failureOf(() => dio.get<Object?>('/api/x')),
      isA<NetworkFailure>(),
    );
  });

  test('cancellation maps to CancelledFailure', () async {
    adapter.enqueue(FakeReply.fail(DioExceptionType.cancel));
    expect(
      await failureOf(() => dio.get<Object?>('/api/x')),
      isA<CancelledFailure>(),
    );
  });

  test(
    'non-JSON error body still yields a ServerFailure with the status',
    () async {
      adapter.enqueue(
        FakeReply.text(
          '<html>Bad gateway</html>',
          status: 502,
          headers: {'content-type': 'text/html'},
        ),
      );
      final failure = await failureOf(() => dio.get<Object?>('/api/x'));
      expect(failure, isA<ServerFailure>());
      final server = failure as ServerFailure;
      expect(server.statusCode, 502);
      expect(server.code, isNull);
      expect(server.serverMessage, isNull);
      // Generic fallback text (English source key without translations loaded).
      expect(server.message, serviceUnavailableKey);
    },
  );

  test('service failures hide supplier diagnostics from customer copy', () {
    const message =
        'HioBuy could not complete this request. Check integration access and try again.';
    for (final (status, code) in [
      (502, 'HIOBUY_REQUEST_FAILED'),
      (null, null),
    ]) {
      final failure = ServerFailure(
        statusCode: status,
        code: code,
        serverMessage: message,
      );
      expect(failure.message, serviceUnavailableKey);
      expect(
        failure.messageWithFallback('Screen-specific fallback'),
        serviceUnavailableKey,
      );
    }
  });

  test('business errors still show their supplied messages', () {
    for (final status in [400, 409, 422, null]) {
      const message = 'Please check the delivery address';
      final failure = ServerFailure(
        statusCode: status,
        code: 'INVALID_ADDRESS',
        serverMessage: message,
      );
      expect(failure.message, message);
      expect(failure.messageWithFallback('Screen-specific fallback'), message);
    }
  });

  test('unexpected exceptions become UnknownFailure', () async {
    final failure = await failureOf(
      () async => throw const FormatException('x'),
    );
    expect(failure, isA<UnknownFailure>());
  });

  test('generic fallbacks are translated keys', () {
    expect(const NetworkFailure().message, startsWith('Network error'));
    expect(const TimeoutFailure().message, contains('timed out'));
    expect(
      const UnauthorizedFailure().message,
      contains('session has expired'),
    );
  });
}
