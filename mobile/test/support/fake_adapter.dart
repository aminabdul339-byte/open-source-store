import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A canned reply, or an error to throw, for [FakeHttpClientAdapter].
class FakeReply {
  FakeReply._({
    required this.raw,
    required this.status,
    required this.headers,
    required this.delay,
    this.error,
  });

  factory FakeReply.json(
    Object? body, {
    int status = 200,
    Map<String, String> headers = const {},
    Duration delay = Duration.zero,
  }) => FakeReply._(
    raw: jsonEncode(body),
    status: status,
    headers: headers,
    delay: delay,
  );

  factory FakeReply.text(
    String raw, {
    int status = 200,
    Map<String, String> headers = const {},
  }) => FakeReply._(
    raw: raw,
    status: status,
    headers: headers,
    delay: Duration.zero,
  );

  factory FakeReply.fail(DioExceptionType type, {Object? cause}) => FakeReply._(
    raw: '',
    status: 0,
    headers: const {},
    delay: Duration.zero,
    error: (options) =>
        DioException(requestOptions: options, type: type, error: cause),
  );

  final String raw;
  final int status;
  final Map<String, String> headers;
  final Duration delay;
  final DioException Function(RequestOptions)? error;
}

/// Dio adapter that never touches the network: replies are queued, requests
/// are recorded.
class FakeHttpClientAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<FakeReply> _replies = [];

  void enqueue(FakeReply reply) => _replies.add(reply);

  RequestOptions get last => requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = _replies.isEmpty
        ? FakeReply.json({'data': null, 'requestId': 'req_default'})
        : _replies.removeAt(0);
    if (reply.delay > Duration.zero) await Future<void>.delayed(reply.delay);
    final error = reply.error;
    if (error != null) throw error(options);
    return ResponseBody.fromString(
      reply.raw,
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final entry in reply.headers.entries) entry.key: [entry.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
