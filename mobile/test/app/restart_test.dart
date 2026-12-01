import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/restart.dart';

int _builds = 0;
final _counter = Provider<int>((ref) => ++_builds);

void main() {
  testWidgets('restart rebuilds the tree with fresh providers, then notifies', (
    tester,
  ) async {
    _builds = 0;
    final messages = <String>[];
    late BuildContext inner;
    await tester.pumpWidget(
      RestartHost(
        notify: messages.add,
        builder: (_) => ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              inner = context;
              return Directionality(
                textDirection: TextDirection.ltr,
                child: Text('count ${ref.watch(_counter)}'),
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('count 1'), findsOneWidget);

    RestartHost.restart(inner, message: 'Switched to prod');
    await tester.pump();
    await tester.pump();

    expect(find.text('count 2'), findsOneWidget);
    expect(messages, ['Switched to prod']);
  });
}
