/// A successful business response `{ data, requestId }`.
///
/// Generated clients already return a typed `...Response200` with `data` and
/// `requestId`; this is for endpoints that are not generated (raw `Dio`
/// calls) or that use another wire format.
final class Envelope<T> {
  const Envelope({required this.data, required this.requestId});

  final T data;
  final String? requestId;

  /// [json] is the decoded response body.
  factory Envelope.fromJson(Object? json, T Function(Object? data) parse) {
    if (json is! Map || !json.containsKey('data')) {
      throw const FormatException(
        'Response is not a { data, requestId } envelope',
      );
    }
    final id = json['requestId'];
    return Envelope(
      data: parse(json['data']),
      requestId: id is String ? id : null,
    );
  }
}
