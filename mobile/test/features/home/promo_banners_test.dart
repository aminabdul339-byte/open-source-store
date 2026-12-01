import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/freight/freight_estimator_page.dart';
import 'package:jiyun_app_client/features/help_center/help_article_page.dart';
import 'package:jiyun_app_client/features/home/widgets/promo_banners.dart';

import 'home_test_support.dart';

PageView _pager(WidgetTester tester) =>
    tester.widget<PageView>(find.byType(PageView));

int _page(WidgetTester tester) => _pager(tester).controller!.page!.round();

Future<HomeFixture> _open(WidgetTester tester) async {
  final f = HomeFixture();
  startAtHome(tester);
  await tester.pumpWidget(await f.app());
  await tester.pumpAndSettle();
  return f;
}

/// Time for the 4 s timer plus the 450 ms slide.
Future<void> _tickAndSlide(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  homeTestSetUp();

  testWidgets('two slides with the canvas copy', (tester) async {
    await _open(tester);
    expect(_pager(tester).childrenDelegate.estimatedChildCount, 2);
    expect(find.text('NEW USER GUIDE'), findsOneWidget);
    expect(find.text('How to buy from China'), findsOneWidget);
    expect(find.text('Step by step, from link to doorstep'), findsOneWidget);
    expect(_page(tester), 0);
  });

  testWidgets('auto-advances every 4 s, wrapping back to the first', (
    tester,
  ) async {
    await _open(tester);

    await tester.pump(const Duration(milliseconds: 3900));
    expect(_page(tester), 0);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_page(tester), 1);
    expect(find.text('FREIGHT ESTIMATOR'), findsOneWidget);
    expect(find.text('Know your shipping cost'), findsOneWidget);

    await _tickAndSlide(tester);
    expect(_page(tester), 0);
  });

  testWidgets('pauses while a finger is down and restarts the timer after', (
    tester,
  ) async {
    await _open(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await tester.pump(const Duration(seconds: 9));
    expect(_page(tester), 0);

    // A cancel, not an up: lifting on the banner would be a tap (it opens
    // the guide article).
    await gesture.cancel();
    // The timer starts over: nothing for 3.9 s, then the slide.
    await tester.pump(const Duration(milliseconds: 3900));
    expect(_page(tester), 0);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_page(tester), 1);
  });

  testWidgets('swiping moves to the next slide', (tester) async {
    await _open(tester);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(_page(tester), 1);
  });

  testWidgets('does not autoplay with reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const _ReducedMotion();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester);
    await tester.pump(const Duration(seconds: 12));
    expect(_page(tester), 0);
  });

  testWidgets('the guide opens its help article, the estimator its page', (
    tester,
  ) async {
    final f = await _open(tester);

    await tester.tap(find.text('How to buy from China'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<HelpArticlePage>(find.byType(HelpArticlePage)).slug,
      newUserGuideSlug,
    );
    expect(f.opened, isEmpty);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    await _tickAndSlide(tester);
    await tester.tap(find.text('Know your shipping cost'));
    await tester.pumpAndSettle();
    expect(find.byType(FreightEstimatorPage), findsOneWidget);
    expect(f.opened, isEmpty);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(FreightEstimatorPage), findsNothing);
  });
}

class _ReducedMotion implements AccessibilityFeatures {
  const _ReducedMotion();

  @override
  bool get disableAnimations => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
