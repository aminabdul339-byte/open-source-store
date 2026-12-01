import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/history/widgets/history_skeleton.dart';
import 'package:jiyun_app_client/features/home/home_page.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/shared/widgets/app_network_image.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../favorites/activity_test_support.dart';
import '../home/home_test_support.dart';

Map<String, Object?> _viewed(
  int id,
  DateTime date, {
  String channel = '1688',
  String? title,
}) => savedProduct(
  'product-$id',
  channel: channel,
  title: title ?? 'Viewed item $id',
  viewedAt: date.millisecondsSinceEpoch,
);

Finder _thumbnail(int id) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics && widget.properties.label == 'Viewed item $id',
);

void main() {
  homeTestSetUp();

  testWidgets('skeleton, server error, retry, empty and Home action', (
    tester,
  ) async {
    final f = ActivityFixture();
    f.http
      ..enqueue(
        activityError('History unavailable', delay: const Duration(seconds: 1)),
      )
      ..enqueue(activityPage([], pageSize: 50));
    await f.open(tester, const BrowsingHistoryRoute().location);
    expect(find.text('Browsing history'), findsOneWidget);
    expect(find.byType(HistorySkeleton), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(f.pages(historyPath), [1, 1]);
    expect(
      f
          .requests(historyPath)
          .every((req) => req.queryParameters['pageSize'] == 50),
      isTrue,
    );
    expect(find.text('No browsing history'), findsOneWidget);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
      EmptyIllustration.history,
    );
    expect(find.text('No more'), findsNothing);

    await tester.tap(find.text('Keep shopping'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('first-load skeleton matches the grouped thumbnail grid', (
    tester,
  ) async {
    final f = ActivityFixture();
    f.http.enqueue(
      activityPage(
        [
          for (var i = 1; i <= 16; i++)
            _viewed(i, DateTime(2026, 11, i <= 8 ? 25 : 24)),
        ],
        pageSize: 50,
        delay: const Duration(seconds: 1),
      ),
    );
    await f.open(tester, const BrowsingHistoryRoute().location);
    final boxes = find.descendant(
      of: find.byType(HistorySkeleton),
      matching: find.byType(SkeletonBox),
    );
    // One date bar and eight thumbnails per day, with no card text bars.
    expect(boxes, findsNWidgets(18));
    final squareSize = tester.getSize(boxes.at(1));
    expect(squareSize.width, squareSize.height);
    final positions = <Offset>[];
    for (final start in [1, 5, 10, 14]) {
      final rowTop = tester.getTopLeft(boxes.at(start)).dy;
      for (var column = 0; column < 4; column++) {
        final box = boxes.at(start + column);
        final position = tester.getTopLeft(box);
        expect(tester.getSize(box), squareSize);
        expect(position.dy, rowTop);
        positions.add(position);
      }
    }
    final dateHeight = tester.getSize(boxes.first).height;

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(boxes, findsNothing);
    expect(tester.getSize(find.text('2026-11-25')).height, dateHeight);
    for (var i = 1; i <= positions.length; i++) {
      final image = find.descendant(
        of: _thumbnail(i),
        matching: find.byType(AppNetworkImage),
      );
      expect(tester.getSize(image), squareSize);
      expect(tester.getTopLeft(image), positions[i - 1]);
    }
  });

  testWidgets(
    'four per row, grouped by local date, and navigates to a product',
    (tester) async {
      final f = ActivityFixture();
      f.http.enqueue(
        activityPage([
          for (var i = 1; i <= 5; i++) _viewed(i, DateTime(2026, 11, 25, 10)),
          _viewed(6, DateTime(2026, 11, 24, 20), channel: 'weidian'),
        ], pageSize: 50),
      );
      await f.open(tester, const BrowsingHistoryRoute().location);
      await tester.pumpAndSettle();

      expect(find.text('2026-11-25'), findsOneWidget);
      expect(find.text('2026-11-24'), findsOneWidget);
      expect(
        tester.getTopLeft(_thumbnail(1)).dy,
        tester.getTopLeft(_thumbnail(4)).dy,
      );
      expect(
        tester.getTopLeft(_thumbnail(5)).dx,
        tester.getTopLeft(_thumbnail(1)).dx,
      );
      expect(
        tester.getTopLeft(_thumbnail(5)).dy,
        greaterThan(tester.getTopLeft(_thumbnail(4)).dy),
      );
      expect(find.text('Viewed item 6'), findsNothing);
      expect(find.text('No more'), findsOneWidget);

      await tester.tap(_thumbnail(6));
      await tester.pumpAndSettle();
      final product = tester.widget<ProductPage>(find.byType(ProductPage));
      expect((product.channel, product.id), ('weidian', 'product-6'));
    },
  );

  testWidgets('paging joins a day across pages and pull refresh starts over', (
    tester,
  ) async {
    final f = ActivityFixture();
    final sameDay = DateTime(2026, 11, 25, 10);
    f.http
      ..enqueue(
        activityPage(
          [for (var i = 1; i <= 50; i++) _viewed(i, sameDay)],
          pageSize: 50,
          total: 52,
        ),
      )
      ..enqueue(
        activityPage(
          [_viewed(51, sameDay), _viewed(52, DateTime(2026, 11, 24))],
          page: 2,
          pageSize: 50,
          total: 52,
          delay: const Duration(seconds: 4),
        ),
      )
      ..enqueue(
        activityPage([_viewed(53, DateTime(2026, 11, 26))], pageSize: 50),
      );
    await f.open(tester, const BrowsingHistoryRoute().location);
    await pumpUntilActivityVisible(tester, _thumbnail(1));
    expect(f.pages(historyPath).first, 1);

    await tester.scrollUntilVisible(
      find.text('Loading more…'),
      300,
      scrollable: activityScrollable,
    );
    expect(f.pages(historyPath), [1, 2]);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No more'),
      200,
      scrollable: activityScrollable,
    );
    expect(
      tester.getTopLeft(_thumbnail(50)).dy,
      tester.getTopLeft(_thumbnail(51)).dy,
    );
    expect(
      tester.getTopLeft(_thumbnail(51)).dx,
      greaterThan(tester.getTopLeft(_thumbnail(50)).dx),
    );
    expect(find.text('2026-11-24'), findsOneWidget);
    expect(_thumbnail(52), findsOneWidget);

    await pullActivityToRefresh(tester);
    expect(f.pages(historyPath), [1, 2, 1]);
    expect(find.text('2026-11-26'), findsOneWidget);
    expect(find.text('2026-11-25'), findsNothing);
    expect(_thumbnail(53), findsOneWidget);
  });
}
