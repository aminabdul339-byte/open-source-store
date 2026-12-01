import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/envelope.dart';

void main() {
  test('unwraps data and requestId', () {
    final envelope = Envelope<int>.fromJson({
      'data': {'n': 3},
      'requestId': 'req_1',
    }, (data) => (data! as Map)['n'] as int);
    expect(envelope.data, 3);
    expect(envelope.requestId, 'req_1');
  });

  test('rejects bodies that are not envelopes', () {
    expect(
      () => Envelope<Object?>.fromJson({'ok': true}, (d) => d),
      throwsFormatException,
    );
  });
}
