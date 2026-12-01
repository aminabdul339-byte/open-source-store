import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/scale.dart';
import 'product_icons.dart';
import 'product_video.dart';

/// The gallery's video slide (canvas "video slide"): dark tile, the video
/// contained, a centred play button while paused, time and progress at the
/// bottom, and a mute toggle. It plays (muted) while [active] and the page is
/// visible, and pauses when swiped away, when another page covers the
/// product, or when the app goes to the background. Tapping the slide
/// pauses / resumes it.
class ProductVideoSlide extends ConsumerStatefulWidget {
  const ProductVideoSlide({super.key, required this.url, required this.active});

  final String url;
  final bool active;

  @override
  ConsumerState<ProductVideoSlide> createState() => _ProductVideoSlideState();
}

class _ProductVideoSlideState extends ConsumerState<ProductVideoSlide>
    with WidgetsBindingObserver {
  late final ProductVideoPlayer _player;
  bool _userPaused = false;
  bool _muted = true;
  bool _appVisible = true;
  bool _routeVisible = true;

  bool get _shouldPlay =>
      widget.active && !_userPaused && _appVisible && _routeVisible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = ref.read(productVideoFactoryProvider)(Uri.parse(widget.url))
      ..addListener(_onPlayerChanged);
    unawaited(
      _player.initialize().then((_) async {
        if (!mounted) return;
        await _player.setMuted(muted: _muted);
        _sync();
      }),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A page pushed over the product disables the tickers of the one below.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible != _routeVisible) {
      _routeVisible = visible;
      _sync();
    }
  }

  @override
  void didUpdateWidget(ProductVideoSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) _userPaused = false;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appVisible = state == AppLifecycleState.resumed;
    _sync();
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  void _sync() {
    if (!_player.initialized) return;
    if (_shouldPlay && !_player.playing) {
      unawaited(_player.play());
    } else if (!_shouldPlay && _player.playing) {
      unawaited(_player.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player
      ..removeListener(_onPlayerChanged)
      ..dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() => _userPaused = !_userPaused);
    _sync();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    unawaited(_player.setMuted(muted: _muted));
  }

  static String _time(Duration d) {
    final seconds = d.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ready = _player.initialized && !_player.failed;
    final paused = !(widget.active && !_userPaused);
    final total = _player.duration.inMilliseconds;
    final progress = total <= 0
        ? 0.0
        : (_player.position.inMilliseconds / total).clamp(0.0, 1.0);
    return ColoredBox(
      color: const Color(0xFF1E1F24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            Center(
              child: AspectRatio(
                aspectRatio: _player.aspectRatio,
                child: _player.buildView(),
              ),
            ),
          Semantics(
            button: true,
            label: paused ? 'Play video'.tr() : 'Pause video'.tr(),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: ready ? _togglePlay : null,
              child: SizedBox.expand(
                child: Center(
                  child: ready && paused
                      ? Container(
                          width: 60.w,
                          height: 60.w,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x73000000),
                          ),
                          alignment: Alignment.center,
                          child: svgIcon(playSvg, size: 26.w),
                        )
                      : null,
                ),
              ),
            ),
          ),
          if (ready) ...[
            PositionedDirectional(
              start: 14.w,
              end: 62.w,
              bottom: 44.w,
              child: IgnorePointer(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      Text(
                        _time(_player.position),
                        style: TextStyle(color: Colors.white, fontSize: 12.sp),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: SizedBox(
                            height: 3,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                const ColoredBox(color: Color(0x4DFFFFFF)),
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: const ColoredBox(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 14.w,
              bottom: 33.w,
              child: Semantics(
                button: true,
                label: _muted ? 'Unmute'.tr() : 'Mute'.tr(),
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: _toggleMute,
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0x66000000),
                    ),
                    alignment: Alignment.center,
                    child: svgIcon(volumeSvg(muted: _muted), size: 18.w),
                  ),
                ),
              ),
            ),
          ],
          if (_player.failed)
            const Center(
              child: Icon(
                Icons.videocam_off_outlined,
                color: Colors.white54,
                size: 40,
              ),
            ),
        ],
      ),
    );
  }
}
