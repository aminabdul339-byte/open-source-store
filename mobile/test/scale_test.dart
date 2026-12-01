import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/theme/scale.dart';

void main() {
  tearDown(() => Scale.factor = 1);

  test('factor is clamped to 0.85..1.0', () {
    expect(Scale.factorFor(320), closeTo(0.85, 1e-9));
    expect(Scale.factorFor(390), 1.0);
    expect(Scale.factorFor(430), 1.0);
    expect(Scale.factorFor(200), 0.85);
  });

  test('.sp and .w at 320', () {
    Scale.factor = Scale.factorFor(320);
    expect(24.sp, closeTo(20.4, 1e-9));
    expect(14.sp, 12);
    expect(16.w, closeTo(13.6, 1e-9));
    expect(10.sp, 10);
  });

  test('.sp and .w at 390 and 430', () {
    for (final width in [390.0, 430.0]) {
      Scale.factor = Scale.factorFor(width);
      expect(24.sp, 24);
      expect(14.sp, 14);
      expect(16.w, 16);
    }
  });
}
