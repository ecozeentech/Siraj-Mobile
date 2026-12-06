import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siraj_muslim/screens/splash_screen.dart';
import 'package:siraj_muslim/services/splash_playback.dart';

void main() {
  testWidgets('shows the original artwork when video startup fails', (
    tester,
  ) async {
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          playback: _FailingPlayback(),
          fallbackHold: const Duration(milliseconds: 20),
          onSequenceComplete: () => completions++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/siraj_splash.png',
    );
    expect(completions, 1);

    await tester.pump(const Duration(seconds: 9));
    expect(completions, 1);
  });

  testWidgets('finishes when the animation reaches the end', (tester) async {
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          playback: _FinishedPlayback(),
          onSequenceComplete: () => completions++,
        ),
      ),
    );
    await tester.pump();
    expect(completions, 1);
    expect(find.byType(Image), findsOneWidget);
  });
}

class _FailingPlayback implements SplashPlayback {
  @override
  Future<void> initialize() async => throw StateError('video unavailable');

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> dispose() async {}

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  bool get isInitialized => false;

  @override
  bool get hasError => true;

  @override
  bool get isPlaying => false;

  @override
  bool get isCompleted => false;

  @override
  Duration get position => Duration.zero;

  @override
  Size get size => Size.zero;

  @override
  Widget buildView() => const SizedBox.shrink();
}

class _FinishedPlayback implements SplashPlayback {
  final List<VoidCallback> _listeners = [];
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    _initialized = true;
  }

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> dispose() async {}

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  bool get isInitialized => _initialized;

  @override
  bool get hasError => false;

  @override
  bool get isPlaying => false;

  @override
  bool get isCompleted => true;

  @override
  Duration get position => const Duration(seconds: 5);

  @override
  Size get size => const Size(652, 1416);

  @override
  Widget buildView() => const SizedBox.expand();
}
