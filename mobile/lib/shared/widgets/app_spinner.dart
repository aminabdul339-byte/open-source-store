import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

/// Canvas spinner: a red quarter arc rotating over a pale red ring. Static
/// when the platform asks for reduced motion.
class AppSpinner extends StatefulWidget {
  const AppSpinner({super.key, this.size = 18});

  /// Canvas size in logical pixels (before scaling).
  final double size;

  @override
  State<AppSpinner> createState() => _AppSpinnerState();
}

class _AppSpinnerState extends State<AppSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = widget.size.w;
    return ExcludeSemantics(
      child: RotationTransition(
        turns: _controller,
        child: CustomPaint(
          size: Size.square(side),
          painter: const _SpinnerPainter(),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  const _SpinnerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Canvas SVG: viewBox 24, r 9, stroke 2.6.
    final unit = size.width / 24;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: 9 * unit);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * unit
      ..color = AppColors.primaryTint;
    canvas.drawCircle(center, 9 * unit, ring);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * unit
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    canvas.drawArc(rect, -math.pi / 2, math.pi / 2, false, arc);
  }

  @override
  bool shouldRepaint(_SpinnerPainter oldDelegate) => false;
}
