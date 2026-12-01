import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/locale_rebuild.dart';

int _builds = 0;

class _Counter extends StatelessWidget {
  const _Counter();

  @override
  Widget build(BuildContext context) {
    _builds++;
    return const SizedBox();
  }
}

Widget _host(Locale locale) => Directionality(
  textDirection: TextDirection.ltr,
  child: LocaleRebuild(locale: locale, child: const _Counter()),
);

void main() {
  setUp(() => _builds = 0);

  testWidgets('const descendants rebuild when the locale changes', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const Locale('en')));
    expect(_builds, 1);

    await tester.pumpWidget(_host(const Locale('en')));
    expect(_builds, 1, reason: 'same locale: const child is not rebuilt');

    await tester.pumpWidget(_host(const Locale('zh')));
    expect(_builds, 2, reason: 'new locale: const child is rebuilt');
  });
}
