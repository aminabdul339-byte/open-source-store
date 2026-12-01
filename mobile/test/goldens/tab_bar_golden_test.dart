import 'package:flutter/material.dart';
import 'package:jiyun_app_client/shared/widgets/app_tab_bar.dart';

import 'golden_support.dart';

Widget _bar(int index, {int? badge}) => Align(
  alignment: Alignment.bottomCenter,
  child: AppTabBar(currentIndex: index, cartBadgeCount: badge, onTap: (_) {}),
);

void main() {
  goldenSuite('tab_bar', [
    GoldenCase('home active', () => _bar(0)),
    GoldenCase('categories active', () => _bar(1)),
    GoldenCase('cart active, badge 3', () => _bar(2, badge: 3)),
    GoldenCase('me active, badge 12', () => _bar(3, badge: 12)),
    GoldenCase('home active', () => _bar(0), textScale: 1.3),
    GoldenCase(
      'cart active, badge 99+',
      () => _bar(2, badge: 120),
      textScale: 1.3,
    ),
  ]);
}
