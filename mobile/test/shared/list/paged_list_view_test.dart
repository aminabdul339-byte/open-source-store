import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/shared/list/paged_list_view.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/test_app.dart';

/// Hands out a completer per requested page so tests can step the list through
/// its states.
class _Server {
  final requested = <int>[];
  final _pending = <int, Completer<List<String>>>{};

  Future<List<String>> fetch(int page) {
    requested.add(page);
    return (_pending[page] = Completer<List<String>>()).future;
  }

  void complete(int page, List<String> items) =>
      _pending[page]!.complete(items);

  void fail(int page, Object error) => _pending[page]!.completeError(error);
}

class _Harness extends StatefulWidget {
  const _Harness({required this.server, this.onRefreshDone});

  final _Server server;
  final Future<void> Function()? onRefreshDone;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late final controller = PagingController<int, String>(
    getNextPageKey: (state) =>
        state.lastPageIsEmpty ? null : state.nextIntPageKey,
    fetchPage: widget.server.fetch,
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PagingListener(
      controller: controller,
      builder: (context, state, fetchNextPage) => PagedListView<String>(
        state: state,
        fetchNextPage: fetchNextPage,
        onRefresh: () async {
          controller.refresh();
          await widget.onRefreshDone?.call();
        },
        emptyCaption: 'No data',
        itemBuilder: (context, item, index) =>
            SizedBox(height: 100, child: Text(item)),
      ),
    );
  }
}

Widget _app(_Server server, {Future<void> Function()? onRefreshDone}) =>
    testApp(
      Scaffold(
        body: _Harness(server: server, onRefreshDone: onRefreshDone),
      ),
    );

void main() {
  testWidgets('skeleton -> items -> loading more -> end', (tester) async {
    final server = _Server();
    await tester.pumpWidget(_app(server));
    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(server.requested, [1]);

    server.complete(1, ['a1', 'a2']);
    await tester.pump();
    await tester.pump();
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('a1'), findsOneWidget);
    // Next page is requested as the last items appear: footer spinner.
    expect(server.requested, [1, 2]);
    expect(find.text('Loading more…'), findsOneWidget);

    server.complete(2, ['b1']);
    await tester.pump();
    await tester.pump();
    expect(find.text('b1'), findsOneWidget);
    expect(server.requested, [1, 2, 3]);

    server.complete(3, []);
    await tester.pump();
    await tester.pump();
    expect(find.text('Loading more…'), findsNothing);
    expect(find.text('No more'), findsOneWidget);
  });

  testWidgets('empty first page shows the empty state', (tester) async {
    final server = _Server();
    await tester.pumpWidget(_app(server));
    await tester.pump();
    server.complete(1, []);
    await tester.pump();
    await tester.pump();
    expect(find.text('No data'), findsOneWidget);
    expect(find.text('No more'), findsNothing);
  });

  testWidgets('first page error shows message and retry reloads', (
    tester,
  ) async {
    final server = _Server();
    await tester.pumpWidget(_app(server));
    await tester.pump();
    server.fail(
      1,
      const ServerFailure(statusCode: 500, code: 'X', serverMessage: 'Boom'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(serviceUnavailableKey), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(server.requested, [1, 1]);
    server.complete(1, ['a1', 'a2']);
    await tester.pump();
    await tester.pump();
    expect(find.text('a1'), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsNothing);
  });

  testWidgets('next page error shows inline retry that refetches', (
    tester,
  ) async {
    final server = _Server();
    await tester.pumpWidget(_app(server));
    await tester.pump();
    server.complete(1, ['a1', 'a2']);
    await tester.pump();
    await tester.pump();
    server.fail(2, const NetworkFailure());
    await tester.pump();
    await tester.pump();
    expect(find.text('a1'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(server.requested, [1, 2, 2]);
    server.complete(2, ['b1']);
    await tester.pump();
    await tester.pump();
    expect(find.text('b1'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('pull to refresh retries from the first-page error', (
    tester,
  ) async {
    final server = _Server();
    await tester.pumpWidget(_app(server));
    await tester.pump();
    server.fail(1, const NetworkFailure());
    await tester.pumpAndSettle();
    final error = find.byType(ErrorState);
    expect(error, findsOneWidget);

    await tester.drag(error, const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(server.requested, [1, 1]);
    server.complete(1, []);
    await tester.pumpAndSettle();
    expect(find.text('No data'), findsOneWidget);
  });

  testWidgets(
    'pull to refresh: pull -> release -> refreshing -> page 1 again',
    (tester) async {
      final server = _Server();
      final refreshDone = Completer<void>();
      await tester.pumpWidget(
        _app(server, onRefreshDone: () => refreshDone.future),
      );
      await tester.pump();
      server.complete(1, ['a1', 'a2']);
      await tester.pump();
      await tester.pump();
      server.complete(2, []);
      await tester.pump();
      await tester.pump();
      expect(find.text('No more'), findsOneWidget);
      expect(server.requested, [1, 2]);

      final gesture = await tester.startGesture(const Offset(200, 200));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      expect(find.text('Pull down to refresh'), findsOneWidget);

      await gesture.moveBy(const Offset(0, 300));
      await tester.pump();
      expect(find.text('Release to refresh'), findsOneWidget);

      await gesture.up();
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Refreshing…'), findsOneWidget);
      // The list was reset: page 1 is requested again.
      expect(server.requested, [1, 2, 1]);

      server.complete(1, ['n1', 'n2']);
      refreshDone.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('n1'), findsOneWidget);
      expect(find.text('a1'), findsNothing);
      expect(find.text('Refreshing…'), findsNothing);
    },
  );

  testWidgets('works in RTL', (tester) async {
    final server = _Server();
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.rtl, child: _app(server)),
    );
    await tester.pump();
    server.complete(1, ['a1', 'a2']);
    await tester.pump();
    await tester.pump();
    expect(find.text('a1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
