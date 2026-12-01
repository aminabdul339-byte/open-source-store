import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/dev/environment_switcher.dart';

import 'me_test_support.dart';

void main() {
  meTestSetUp();

  testWidgets('Me has no environment line when dev tools are off (release)', (
    tester,
  ) async {
    final f = MeFixture();
    startAtHome(tester);
    await tester.pumpWidget(
      f.app(extraOverrides: [devToolsEnabledProvider.overrideWithValue(false)]),
    );
    await tester.pumpAndSettle();
    await openMe(tester);

    expect(find.text('Welcome! Join us to get started'), findsOneWidget);
    expect(find.textContaining('local · '), findsNothing);
    expect(find.textContaining('127.0.0.1'), findsNothing);
    expect(find.textContaining('10.0.2.2'), findsNothing);
  });
}
