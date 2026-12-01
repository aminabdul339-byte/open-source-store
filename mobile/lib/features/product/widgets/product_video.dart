import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

/// What the gallery's video slide needs from a player. A seam so widget tests
/// run without the platform video plugin.
abstract interface class ProductVideoPlayer implements Listenable {
  bool get initialized;
  bool get failed;
  bool get playing;
  Duration get position;
  Duration get duration;
  double get aspectRatio;

  Future<void> initialize();
  Future<void> play();
  Future<void> pause();
  Future<void> setMuted({required bool muted});

  /// The picture; sized by the caller.
  Widget buildView();
  void dispose();
}

typedef ProductVideoFactory = ProductVideoPlayer Function(Uri url);

/// Creates the player for a product video URL.
final productVideoFactoryProvider = Provider<ProductVideoFactory>(
  (ref) =>
      (url) => VideoPlayerProductVideo(VideoPlayerController.networkUrl(url)),
);

class VideoPlayerProductVideo extends ChangeNotifier
    implements ProductVideoPlayer {
  VideoPlayerProductVideo(this._controller) {
    _controller.addListener(notifyListeners);
  }

  final VideoPlayerController _controller;
  bool _initFailed = false;

  @override
  bool get initialized => _controller.value.isInitialized;

  @override
  bool get failed => _initFailed || _controller.value.hasError;

  @override
  bool get playing => _controller.value.isPlaying;

  @override
  Duration get position => _controller.value.position;

  @override
  Duration get duration => _controller.value.duration;

  @override
  double get aspectRatio => initialized && _controller.value.aspectRatio > 0
      ? _controller.value.aspectRatio
      : 1;

  @override
  Future<void> initialize() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
    } on Object {
      _initFailed = true;
    }
    notifyListeners();
  }

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> setMuted({required bool muted}) =>
      _controller.setVolume(muted ? 0 : 1);

  @override
  Widget buildView() => VideoPlayer(_controller);

  @override
  void dispose() {
    _controller
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
