import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/account/data/account_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';

void main() {
  late FakeHttpClientAdapter http;
  late AccountRepository repo;

  setUp(() {
    http = FakeHttpClientAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example'))
      ..httpClientAdapter = http;
    repo = AccountRepository(dio: dio, api: Api(dio));
  });

  Object? body(RequestOptions r) =>
      r.data is String ? jsonDecode(r.data as String) : r.data;

  test('changePassword posts both passwords to Better Auth', () async {
    http.enqueue(
      FakeReply.json({
        'token': null,
        'user': {'id': 'u1'},
      }),
    );
    await repo.changePassword('old-pass', 'new-pass');
    expect(http.last.method, 'POST');
    expect(http.last.path, '/api/auth/change-password');
    expect(body(http.last), {
      'currentPassword': 'old-pass',
      'newPassword': 'new-pass',
    });
  });

  test('changePassword maps a Better Auth error to ServerFailure', () async {
    http.enqueue(
      FakeReply.json({
        'code': 'INVALID_PASSWORD',
        'message': 'Invalid password',
      }, status: 400),
    );
    await expectLater(
      repo.changePassword('x', 'y'),
      throwsA(
        isA<ServerFailure>().having(
          (f) => f.serverMessage,
          'message',
          'Invalid password',
        ),
      ),
    );
  });

  test('requestEmailChange returns the pending address', () async {
    http.enqueue(
      FakeReply.json({
        'data': {'pendingEmail': 'new@example.com'},
        'requestId': 'r1',
      }),
    );
    final pending = await repo.requestEmailChange(
      email: 'new@example.com',
      password: 'secret',
    );
    expect(pending, 'new@example.com');
    expect(http.last.path, '/api/me/email');
    expect(body(http.last), {
      'email': 'new@example.com',
      'password': 'secret',
      'code': '',
    });
  });

  test('challenge, resend and cancel hit their endpoints', () async {
    http
      ..enqueue(
        FakeReply.json({
          'data': {'ok': true},
          'requestId': 'r',
        }),
      )
      ..enqueue(
        FakeReply.json({
          'data': {'pendingEmail': 'new@example.com'},
          'requestId': 'r',
        }),
      )
      ..enqueue(
        FakeReply.json({
          'data': {'ok': true},
          'requestId': 'r',
        }),
      );
    await repo.sendEmailChallenge();
    await repo.resendEmailChange();
    await repo.cancelEmailChange();
    expect(
      [for (final r in http.requests) '${r.method} ${r.path}'],
      [
        'POST /api/me/email/challenge',
        'POST /api/me/email/resend',
        'POST /api/me/email/cancel',
      ],
    );
  });
}
