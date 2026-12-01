import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Canvas artboards are 390 wide. Narrow phones shrink (down to 0.85),
/// larger phones keep the canvas sizes. Call [init] from the
/// `MaterialApp.router` builder. Use `.w` / `.sp` only inside `build()`.
abstract final class Scale {
  static const designWidth = 390.0;
  static double factor = 1;

  static void init(BuildContext context) {
    factor = factorFor(MediaQuery.sizeOf(context).width);
  }

  static double factorFor(double width) =>
      (width / designWidth).clamp(0.85, 1.0);
}

extension ScaleNum on num {
  /// Spacing, widths, icon sizes.
  double get w => this * Scale.factor;

  /// Font sizes: scaled, but never below 12 (or the value itself if smaller).
  double get sp => math.max(this * Scale.factor, math.min(toDouble(), 12));
}
