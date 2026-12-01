import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/idempotency.dart';

void main() {
  test('one action keeps its key across retries', () {
    final action = IdempotencyKey();
    final sent = [for (var attempt = 0; attempt < 3; attempt++) action.value];
    expect(sent.toSet(), hasLength(1));
    expect(action.header, {'Idempotency-Key': action.value});
  });

  test('a new action gets a new uuid v4 key', () {
    final a = IdempotencyKey();
    final b = IdempotencyKey();
    expect(a.value, isNot(b.value));
    expect(
      a.value,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });
}
