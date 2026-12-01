import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/shared/widgets/app_tab_bar.dart';

import '../../support/test_app.dart';

Widget _bar({
  int index = 0,
  int? badge,
  ValueChanged<int>? onTap,
  bool disableAnimations = false,
}) => testApp(
  Scaffold(
    bottomNavigationBar: AppTabBar(
      currentIndex: index,
      cartBadgeCount: badge,
      onTap: onTap ?? (_) {},
    ),
  ),
  disableAnimations: disableAnimations,
);

double _scaleOfTab(WidgetTester tester, int tab) => tester
    .widget<ScaleTransition>(
      find
          .descendant(
            of: find.byType(AppTabBar),
            matching: find.byType(ScaleTransition),
          )
          .at(tab),
    )
    .scale
    .value;

void main() {
  testWidgets('shows the four labels and reports taps by index', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(_bar(onTap: taps.add));
    for (final label in ['Home', 'Categories', 'Cart', 'Me']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Me'));
    await tester.tap(find.text('Categories'));
    expect(taps, [3, 1]);
  });

  testWidgets('selected tab is bold red, others grey', (tester) async {
    await tester.pumpWidget(_bar(index: 1));
    TextStyle style(String label) =>
        tester.widget<Text>(find.text(label)).style!;
    expect(style('Categories').fontWeight, FontWeight.w700);
    expect(style('Categories').color, const Color(0xFFCF0C02));
    expect(style('Home').fontWeight, FontWeight.w500);
    expect(style('Home').color, const Color(0xFF6B7078));
  });

  testWidgets('badge is hidden for null and 0, shown for a count', (
    tester,
  ) async {
    await tester.pumpWidget(_bar());
    expect(find.text('3'), findsNothing);
    await tester.pumpWidget(_bar(badge: 0));
    expect(find.text('0'), findsNothing);
    await tester.pumpWidget(_bar(badge: 3));
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(_bar(badge: 120));
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('semantics: button, selected state, cart label with count', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_bar(badge: 3));

    expect(
      tester.getSemantics(find.bySemanticsLabel('Home')),
      matchesSemantics(
        label: 'Home',
        isButton: true,
        hasTapAction: true,
        isSelected: true,
        hasSelectedState: true,
        hasEnabledState: false,
      ),
    );
    final cart = tester.getSemantics(find.bySemanticsLabel('Cart, 3 items'));
    expect(
      cart,
      matchesSemantics(
        label: 'Cart, 3 items',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('newly selected icon pops (scale moves)', (tester) async {
    await tester.pumpWidget(_bar(index: 0));
    expect(_scaleOfTab(tester, 1), 1);
    await tester.pumpWidget(_bar(index: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scaleOfTab(tester, 1), isNot(1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_scaleOfTab(tester, 1), 1);
  });

  testWidgets('no pop animation when animations are disabled', (tester) async {
    await tester.pumpWidget(_bar(index: 0, disableAnimations: true));
    await tester.pumpWidget(_bar(index: 1, disableAnimations: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scaleOfTab(tester, 1), 1);
  });
}
