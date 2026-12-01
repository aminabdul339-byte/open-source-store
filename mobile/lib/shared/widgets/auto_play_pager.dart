import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

/// Paging carousel with autoplay: advances every [interval] (wrapping from the
/// last page back to the first), pauses while a finger is down, restarts its
/// timer after any touch, does not run for reduced motion, a single page, or
/// while its tab is hidden. Dots are drawn by `smooth_page_indicator`.
///
/// Sizing comes from the parent (give it a bounded height, for example with
/// `AspectRatio`).
class AutoPlayPager extends StatefulWidget {
  const AutoPlayPager({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.interval = const Duration(seconds: 4),
    this.indicatorEffect,
    this.indicatorPadding = const EdgeInsetsDirectional.only(
      end: 14,
      bottom: 12,
    ),
    this.onPageChanged,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Duration interval;

  /// Dots look; null hides the dots.
  final IndicatorEffect? indicatorEffect;

  /// Where the dots sit, from the bottom end corner.
  final EdgeInsetsDirectional indicatorPadding;
  final ValueChanged<int>? onPageChanged;

  @override
  State<AutoPlayPager> createState() => _AutoPlayPagerState();
}

class _AutoPlayPagerState extends State<AutoPlayPager> {
  static const _slide = Duration(milliseconds: 450);
  static const _slideCurve = Cubic(0.2, 0.8, 0.2, 1);

  final _controller = PageController();
  Timer? _timer;
  bool _touching = false;
  bool? _reduceMotion;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _restartTimer();
    }
  }

  @override
  void didUpdateWidget(AutoPlayPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemCount != widget.itemCount ||
        oldWidget.interval != widget.interval) {
      _restartTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool get _canRun =>
      widget.itemCount > 1 && _reduceMotion == false && !_touching;

  void _restartTimer() {
    _timer?.cancel();
    _timer = _canRun
        ? Timer.periodic(widget.interval, (_) => _advance())
        : null;
  }

  void _advance() {
    // The shell keeps hidden tabs alive; do not animate them.
    if (!mounted || !_canRun || !TickerMode.valuesOf(context).enabled) return;
    if (!_controller.hasClients) return;
    _goTo((_page + 1) % widget.itemCount);
  }

  void _goTo(int page) => unawaited(
    _controller.animateToPage(page, duration: _slide, curve: _slideCurve),
  );

  void _touch({required bool down}) {
    _touching = down;
    _restartTimer();
  }

  @override
  Widget build(BuildContext context) {
    final effect = widget.indicatorEffect;
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (_) => _touch(down: true),
          onPointerUp: (_) => _touch(down: false),
          onPointerCancel: (_) => _touch(down: false),
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.itemCount,
            itemBuilder: widget.itemBuilder,
            onPageChanged: (page) {
              setState(() => _page = page);
              widget.onPageChanged?.call(page);
            },
          ),
        ),
        if (effect != null && widget.itemCount > 1)
          PositionedDirectional(
            end: widget.indicatorPadding.end,
            bottom: widget.indicatorPadding.bottom,
            child: AnimatedSmoothIndicator(
              activeIndex: _page,
              count: widget.itemCount,
              effect: effect,
              onDotClicked: _goTo,
            ),
          ),
      ],
    );
  }
}
