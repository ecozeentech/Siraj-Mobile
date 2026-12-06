import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../utils/app_constants.dart';

/// Playback surface for the approved splash animation.
abstract class SplashPlayback {
  Future<void> initialize();
  Future<void> play();
  Future<void> pause();
  Future<void> dispose();
  void addListener(VoidCallback listener);
  void removeListener(VoidCallback listener);
  bool get isInitialized;
  bool get hasError;
  bool get isPlaying;
  bool get isCompleted;
  Duration get position;
  Size get size;
  Widget buildView();
}

class VideoSplashPlayback implements SplashPlayback {
  VideoSplashPlayback({this.asset = AppAssets.splashVideo});

  final String asset;
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;

  VideoPlayerController get _required {
    final controller = _controller;
    if (controller == null) {
      throw StateError('Splash video is not initialized');
    }
    return controller;
  }

  @override
  Future<void> initialize() async {
    final controller = VideoPlayerController.asset(asset);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(false);
      await controller.setVolume(1);
      _initialized = true;
    } on Object {
      _failed = true;
      rethrow;
    }
  }

  @override
  Future<void> play() => _required.play();

  @override
  Future<void> pause() async {
    final controller = _controller;
    if (controller == null || !_initialized) return;
    await controller.pause();
  }

  @override
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
  }

  @override
  void addListener(VoidCallback listener) => _required.addListener(listener);

  @override
  void removeListener(VoidCallback listener) {
    _controller?.removeListener(listener);
  }

  @override
  bool get isInitialized => _initialized && !_failed;

  @override
  bool get hasError => _failed || (_controller?.value.hasError ?? false);

  @override
  bool get isPlaying => _controller?.value.isPlaying ?? false;

  @override
  bool get isCompleted => _controller?.value.isCompleted ?? false;

  @override
  Duration get position => _controller?.value.position ?? Duration.zero;

  @override
  Size get size => _controller?.value.size ?? Size.zero;

  @override
  Widget buildView() {
    final controller = _controller;
    final width = size.width;
    final height = size.height;
    if (controller == null || width <= 0 || height <= 0) {
      return const SizedBox.shrink();
    }
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: width,
        height: height,
        child: VideoPlayer(controller),
      ),
    );
  }
}
