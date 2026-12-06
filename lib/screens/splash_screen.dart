import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../services/splash_playback.dart';
import '../utils/app_constants.dart';

/// Plays the supplied splash animation over the supplied still artwork.
///
/// The artwork is not cropped, stretched, or redrawn. [BoxFit.contain] keeps
/// the original aspect ratio on every screen size.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onSequenceComplete,
    this.playback,
    this.fallbackHold = AppConfig.splashFallbackHold,
    this.videoWatchdog = AppConfig.videoWatchdog,
  });

  final VoidCallback onSequenceComplete;
  final SplashPlayback? playback;
  final Duration fallbackHold;
  final Duration videoWatchdog;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver {
  SplashPlayback? _playback;
  Timer? _watchdog;
  Timer? _fallback;
  bool _showVideo = false;
  bool _completed = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  Future<void> _start() async {
    final playback = widget.playback ?? VideoSplashPlayback();
    _playback = playback;
    try {
      await playback.initialize().timeout(AppConfig.videoInitTimeout);
    } on Object {
      _armFallback();
      return;
    }
    if (!mounted) return;
    if (!playback.isInitialized || playback.hasError) {
      _armFallback();
      return;
    }
    playback.addListener(_onPlayback);
    _listening = true;
    try {
      await playback.play();
    } on Object {
      _armFallback();
      return;
    }
    _watchdog = Timer(widget.videoWatchdog, _complete);
    _onPlayback();
  }

  void _onPlayback() {
    final playback = _playback;
    if (playback == null || _completed || !mounted) return;
    final visible = playback.position > Duration.zero && !playback.hasError;
    if (visible != _showVideo) setState(() => _showVideo = visible);
    if (playback.isCompleted) _complete();
  }

  void _armFallback() {
    _fallback?.cancel();
    _fallback = Timer(widget.fallbackHold, _complete);
  }

  void _complete() {
    if (_completed) return;
    _completed = true;
    _watchdog?.cancel();
    _fallback?.cancel();
    widget.onSequenceComplete();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final playback = _playback;
    if (playback == null || !playback.isInitialized || playback.isCompleted) {
      return;
    }
    if (state == AppLifecycleState.paused) {
      unawaited(playback.pause());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(playback.play());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watchdog?.cancel();
    _fallback?.cancel();
    final playback = _playback;
    if (playback != null && _listening) playback.removeListener(_onPlayback);
    unawaited(playback?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: SirajColors.green,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: ColoredBox(
        color: SirajColors.green,
        child: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                AppAssets.splashImage,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                semanticLabel: 'SIRAJ MUSLIM',
              ),
              if (_showVideo && _playback != null)
                Positioned.fill(child: _playback!.buildView()),
            ],
          ),
        ),
      ),
    );
  }
}
