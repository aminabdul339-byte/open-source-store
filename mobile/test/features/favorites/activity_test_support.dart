import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const favoritesPath = '/api/favorites';
const shopsPath = '/api/shop-subscriptions';
const historyPath = '/api/browsing-history';

Map<String, Object?> savedProduct(
  String id, {
  String channel = '1688',
  String? title,
  int? viewedAt,
}) => {
  'id': 'saved-$id',
  'channel': channel,
  'productId': id,
  'product': {
    'id': id,
    'channel': channel,
    'title': {'en': ?title},
    'sourceUrl': null,
    'images': <String>[],
    'variants': <Object>[],
    'pricing': 'preview_required',
  },
  'createdAt': 0,
  if (viewedAt == null) 'updatedAt': 0 else 'lastViewedAt': viewedAt,
};

FakeReply activityPage(
  List<Map<String, Object?>> items, {
  required int pageSize,
  int page = 1,
  int? total,
  Duration delay = Duration.zero,
}) => FakeReply.json({
  'data': {
    'items': items,
    'page': page,
    'pageSize': pageSize,
    'total': total ?? items.length,
  },
  'requestId': 'req_activity',
}, delay: delay);

FakeReply activityError(String message, {Duration delay = Duration.zero}) =>
    FakeReply.json(
      {
        'error': {'code': 'UNAVAILABLE', 'message': message},
      },
      status: 503,
      delay: delay,
    );

class ActivityFixture {
  final http = FakeHttpClientAdapter();
  final app = HomeFixture(token: 'stored');

  GoRouter get router => app.container.read(routerProvider);

  Iterable<RequestOptions> requests(String path) =>
      http.requests.where((request) => request.path == path);

  List<Object?> pages(String path) =>
      requests(path).map((request) => request.queryParameters['page']).toList();

  Future<void> open(WidgetTester tester, String location) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump();
  }
}

Finder get activityScrollView => find.byType(CustomScrollView);
Finder get activityScrollable =>
    find.descendant(of: activityScrollView, matching: find.byType(Scrollable));

Future<void> pumpUntilActivityVisible(
  WidgetTester tester,
  Finder finder,
) async {
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(finder, findsOneWidget);
}

Future<void> pullActivityToRefresh(WidgetTester tester) async {
  tester.state<ScrollableState>(activityScrollable).position.jumpTo(0);
  await tester.pumpAndSettle();
  await tester.drag(activityScrollView, const Offset(0, 350));
  await tester.pumpAndSettle();
}
