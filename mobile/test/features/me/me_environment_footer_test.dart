import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/dev/environment_switcher.dart';

import 'me_test_support.dart';

// One test per file, like the other Me tests: a second EasyLocalization boot
// in the same isolate does not finish loading.
void main() {
  meTestSetUp();

  testWidgets('Me shows the environment line in debug builds', (tester) async {
    final f = MeFixture();
    startAtHome(tester);
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    await openMe(tester);

    expect(find.byType(EnvironmentFooter), findsOneWidget);
    expect(find.textContaining('local · '), findsOneWidget);
  });
}
