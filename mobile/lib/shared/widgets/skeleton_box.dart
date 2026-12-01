import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

/// A shimmering placeholder block (canvas `.sk`). [width] null fills the
/// parent. Heights are canvas pixels, not scaled with text.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 6,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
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
    final radius = BorderRadius.circular(widget.radius);
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.width?.w,
        height: widget.height,
        child: _reduceMotion
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.skeletonBase,
                  borderRadius: radius,
                ),
              )
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  // Canvas: 400px gradient tile sliding from -200px to 200px.
                  final t = _controller.value;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        colors: const [
                          AppColors.skeletonBase,
                          AppColors.skeletonHighlight,
                          AppColors.skeletonBase,
                        ],
                        begin: AlignmentDirectional(-3 + 4 * t, 0),
                        end: AlignmentDirectional(-1 + 4 * t, 0),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
