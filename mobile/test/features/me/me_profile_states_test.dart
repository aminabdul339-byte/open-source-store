import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/gen/account/models/me.dart';
import 'package:mocktail/mocktail.dart';

import 'me_test_support.dart';

void main() {
  meTestSetUp();

  testWidgets('loading shows a skeleton and an error offers a retry', (
    tester,
  ) async {
    final f = MeFixture(token: 'stored');
    final pending = Completer<Me>();
    var calls = 0;
    when(() => f.repo.fetchMe()).thenAnswer((_) {
      calls++;
      if (calls == 1) return pending.future;
      return Future.value(fakeMe());
    });
    startAtHome(tester);
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Welcome! Join us to get started'), findsNothing);
    expect(find.text('Alex Chen'), findsNothing);

    pending.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(
      find.text('Network error, check your connection and try again'),
      findsOneWidget,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Alex Chen'), findsOneWidget);
  });
}
