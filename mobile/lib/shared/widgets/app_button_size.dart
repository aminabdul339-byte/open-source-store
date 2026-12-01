import 'package:flutter/widgets.dart';

import '../../core/theme/scale.dart';

/// Canvas button geometries shared by [PrimaryButton] and [SecondaryButton].
enum AppButtonSize {
  /// Full-width pill: 44 high, radius 22, 14/700.
  pill(height: 44, radius: 22, weight: FontWeight.w700),

  /// Large pill for empty-state actions: 48 high, radius 24, 14/600.
  cart(height: 48, radius: 24, weight: FontWeight.w600),

  /// Confirm Order action: 46 high, radius 23, 15/600.
  checkout(height: 46, radius: 23, weight: FontWeight.w600, fontSize: 15),

  /// Auth form action (Login / Sign Up / Reset): 48 high, radius 24, 15/700.
  form(height: 48, radius: 24, weight: FontWeight.w700, fontSize: 15),

  /// Top-up payment action: 48 high, radius 12, 15/700.
  topUp(height: 48, radius: 12, weight: FontWeight.w700, fontSize: 15),

  /// Transfer and Done actions: 48 high, radius 24, 15/600.
  transfer(height: 48, radius: 24, weight: FontWeight.w600, fontSize: 15),

  /// Dialog action: 42 high, radius 10, 14/600.
  dialog(height: 42, radius: 10, weight: FontWeight.w600),

  /// Inline action such as "Try again": 32 high, radius 6, 14/400.
  small(height: 32, radius: 6, weight: FontWeight.w400);

  const AppButtonSize({
    required this.height,
    required this.radius,
    required this.weight,
    this.fontSize = 14,
  });

  final double height;
  final double radius;
  final FontWeight weight;

  /// Canvas label size before scaling.
  final double fontSize;

  /// Horizontal padding; the pill and dialog buttons stretch instead.
  double get horizontalPadding => switch (this) {
    small => 12.w,
    checkout => 26.w,
    _ => 16.w,
  };
}
