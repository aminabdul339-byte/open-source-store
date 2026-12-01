import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show AsyncValueExtensions;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/features/messages/data/notifications.dart';
import 'package:jiyun_app_client/features/messages/messages_page.dart';
import 'package:jiyun_app_client/features/messages/unread_message_count.dart';
import 'package:jiyun_app_client/features/messages/widgets/notification_card.dart';
import 'package:jiyun_app_client/shared/widgets/app_header.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const _list = '/api/notifications';
const _read = '/api/notifications/read';

Map<String, Object?> _notification(
  String id, {
  String title = 'Package received',
  String body = 'PKG-10482 arrived at the warehouse.',
  String href = '/app/packages/pk_1',
  bool read = false,
}) => {
  'id': id,
  'type': 'package',
  'title': title,
  'body': body,
  'href': href,
  'read': read,
  'createdAt': '2026-11-24T15:42:00Z',
};

FakeReply _notifications(List<Map<String, Object?>> items) =>
    FakeReply.json({'data': items, 'requestId': 'req_n'});

FakeReply _failure(String? message, {Duration delay = Duration.zero}) =>
    FakeReply.json(
      message == null
          ? <String, Object?>{}
          : {
              'error': {'code': 'UNAVAILABLE', 'message': message},
            },
      status: 503,
      delay: delay,
    );

FakeReply _readOk({Duration delay = Duration.zero}) => FakeReply.json({
  'data': {'ok': true},
  'requestId': 'req_read',
}, delay: delay);

class _Fixture {
  final http = FakeHttpClientAdapter();
  late HomeFixture app;
  int unreadBuilds = 0;

  int count(String path) => http.requests.where((r) => r.path == path).length;

  String get location =>
      app.container.read(routerProvider).state.uri.toString();

  /// Closes Messages; Home (paused underneath) refetches its badge.
  Future<void> back(WidgetTester tester) async {
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
  }

  /// Home, then the bell (as a customer gets to Messages).
  Future<void> open(WidgetTester tester, {bool preload = false}) async {
    startAtHome(tester);
    app = HomeFixture(
      token: 'stored',
      unreadLoader: () async {
        unreadBuilds++;
        return 0;
      },
    );
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
    final cache = preload
        ? app.container.listen(notificationsProvider, (_, _) {})
        : null;
    if (cache != null) {
      await tester.pumpAndSettle();
      expect(cache.read().hasValue, isTrue);
      expect(count(_read), 0);
    }
    await tester.tap(find.bySemanticsLabel('Messages'));
    await tester.pump();
    await tester.pump();
    cache?.close();
  }
}

int _dots(WidgetTester tester) => find
    .byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Unread')
    .evaluate()
    .length;

void main() {
  homeTestSetUp();

  testWidgets('five skeleton cards, then error and retry to the list', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _failure('Inbox unavailable', delay: const Duration(seconds: 1)),
      )
      ..enqueue(_notifications([_notification('1')]))
      ..enqueue(_readOk());
    await f.open(tester);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsNWidgets(20));
    final cards = find.descendant(
      of: find.byType(NotificationsSkeleton),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border != null,
      ),
    );
    expect(cards, findsNWidgets(5));
    expect(
      tester.widgetList<DecoratedBox>(cards).map((card) => card.decoration),
      everyElement(
        BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    final firstCard = tester.getRect(cards.first);
    expect(tester.getRect(cards.at(1)).top - firstCard.bottom, 12);
    final bars = find.descendant(
      of: cards.first,
      matching: find.byType(SkeletonBox),
    );
    final contentWidth = firstCard.width - 32;
    const widthFactors = [0.6, 1.0, 0.66, 0.4];
    for (var i = 0; i < widthFactors.length; i++) {
      expect(
        tester.getSize(bars.at(i)).width,
        closeTo(contentWidth * widthFactors[i], 0.01),
      );
    }
    expect(f.count(_read), 0);

    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(f.count(_list), 2);
    expect(f.count(_read), 1);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Package received'), findsOneWidget);
  });

  testWidgets('empty list shows the messages illustration', (tester) async {
    final f = _Fixture();
    f.http.enqueue(_notifications([]));
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.text('No messages yet'), findsOneWidget);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
      EmptyIllustration.messages,
    );
    expect(f.count(_read), 0);
    expect(find.text('No more'), findsNothing);
  });

  testWidgets('cards show server text, unread dot and time', (tester) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _notifications([
          _notification('1', title: 'Shipment ready', body: 'Line 1\nLine 2'),
          _notification('2', read: true, href: '/app/wallet'),
          _notification('3', href: '/somewhere/else'),
        ]),
      )
      ..enqueue(_readOk());
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.text('Shipment ready'), findsOneWidget);
    expect(find.text('Line 1\nLine 2'), findsOneWidget);
    expect(_dots(tester), 2);
    expect(tester.widget<AppHeader>(find.byType(AppHeader)).trailing, isNull);
    expect(find.bySemanticsLabel('Mark all as read'), findsNothing);
    expect(find.text('View details'), findsNothing);
    final card = find.widgetWithText(NotificationCard, 'Shipment ready');
    expect(
      find.descendant(of: card, matching: find.byType(InkWell)),
      findsNothing,
    );
    expect(
      tester
          .getSemantics(find.text('Shipment ready'))
          .getSemanticsData()
          .flagsCollection
          .isButton,
      isFalse,
    );
    expect(
      find.textContaining(RegExp(r'^Nov 2[45], 2026, \d{1,2}:\d\d [AP]M$')),
      findsNWidgets(3),
    );
    expect(find.text('No more'), findsNothing);
    await tester.tapAt(tester.getTopLeft(card) + const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(f.location, '/messages');
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('all-read messages make no read request', (tester) async {
    final f = _Fixture();
    f.http.enqueue(_notifications([_notification('1', read: true)]));
    await f.open(tester);
    await tester.pumpAndSettle();

    expect(f.count(_read), 0);
    final header = find.byType(AppHeader);
    expect(tester.widget<AppHeader>(header).trailing, isNull);
    expect(
      tester.getCenter(find.text('Messages')).dx,
      tester.getCenter(header).dx,
    );
  });

  testWidgets('opening posts once, keeps dots and invalidates the badge', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _notifications([_notification('1'), _notification('2', read: true)]),
      )
      ..enqueue(_readOk(delay: const Duration(seconds: 2)));
    await f.open(tester);
    final badge = f.app.container.listen(unreadMessageCountProvider, (_, _) {});
    addTearDown(badge.close);
    await tester.pumpAndSettle();
    final builds = f.unreadBuilds;
    expect(_dots(tester), 1);
    expect(f.count(_read), 1);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(f.unreadBuilds, greaterThan(builds));
    await f.app.container.read(localeProvider.notifier).set(const Locale('fr'));
    await tester.pumpAndSettle();
    expect(f.count(_read), 1);
    expect(f.http.requests.where((r) => r.path == _read).single.method, 'POST');
    expect(_dots(tester), 1);
    expect(find.text('Package received'), findsNWidgets(2));
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('opening with an already loaded list also posts once', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_notifications([_notification('1')]))
      ..enqueue(_readOk());
    await f.open(tester, preload: true);
    await tester.pumpAndSettle();
    expect(f.count(_list), 1);
    expect(f.count(_read), 1);
    expect(_dots(tester), 1);
  });

  testWidgets('a failed read request is silent and retries after refresh', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_notifications([_notification('1')]))
      ..enqueue(_failure('Could not mark messages'))
      ..enqueue(_notifications([_notification('2', title: 'New title')]))
      ..enqueue(_readOk());
    await f.open(tester);
    await tester.pumpAndSettle();

    expect(f.app.toaster.messages, isEmpty);
    expect(f.count(_read), 1);
    expect(_dots(tester), 1);

    await tester.fling(
      find.text('Package received'),
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();
    expect(f.count(_list), 2);
    expect(f.count(_read), 2);
    expect(find.text('New title'), findsOneWidget);
    expect(_dots(tester), 1);
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('pull to refresh reloads the list and the badge', (tester) async {
    final f = _Fixture();
    f.http
      ..enqueue(_notifications([_notification('1', title: 'Old title')]))
      ..enqueue(_readOk())
      ..enqueue(_notifications([_notification('1', title: 'New title')]))
      ..enqueue(_readOk())
      ..enqueue(_failure('Refresh failed'));
    await f.open(tester);
    await tester.pumpAndSettle();
    final builds = f.unreadBuilds;

    await tester.fling(find.text('Old title'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(f.count(_list), 2);
    expect(f.count(_read), 2);
    expect(find.text('New title'), findsOneWidget);
    expect(find.text('Old title'), findsNothing);

    // A failed refresh keeps the rows and says why.
    await tester.fling(find.text('New title'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.text('New title'), findsOneWidget);
    expect(f.count(_read), 2);
    expect(f.app.toaster.messages, ['error: $serviceUnavailableKey']);
    await f.back(tester);
    expect(f.unreadBuilds, greaterThan(builds));
  });

  testWidgets('new unread lists wait for the pending read request', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_notifications([_notification('1')]))
      ..enqueue(_readOk(delay: const Duration(seconds: 8)))
      ..enqueue(_notifications([_notification('2', title: 'New message')]))
      ..enqueue(_notifications([_notification('3', title: 'Latest message')]))
      ..enqueue(_readOk())
      ..enqueue(_readOk());
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(f.count(_read), 1);

    await tester.fling(
      find.text('Package received'),
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('New message'), findsOneWidget);
    expect(f.count(_read), 1);

    await tester.fling(find.text('New message'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Latest message'), findsOneWidget);
    expect(f.count(_read), 1);

    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(f.count(_read), 3);
    expect(_dots(tester), 1);
  });

  testWidgets('the Home bell badge refetches when Messages is closed', (
    tester,
  ) async {
    final f = _Fixture();
    f.http.enqueue(_notifications([_notification('1', read: true)]));
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.byType(MessagesPage), findsOneWidget);
    final builds = f.unreadBuilds;

    f.app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(find.byType(MessagesPage), findsNothing);
    expect(f.unreadBuilds, greaterThan(builds));
  });
}
