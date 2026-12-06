import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'config/app_config.dart';
import 'screens/splash_screen.dart';
import 'screens/webview_screen.dart';
import 'services/connectivity_service.dart';
import 'services/deep_link_service.dart';
import 'services/permission_service.dart';
import 'services/splash_service.dart';
import 'utils/app_constants.dart';

class SirajApp extends StatefulWidget {
  const SirajApp({super.key});

  @override
  State<SirajApp> createState() => _SirajAppState();
}

class _SirajAppState extends State<SirajApp> {
  final SplashCoordinator _splash = SplashCoordinator();
  final ConnectivityService _connectivity = ConnectivityService();
  final DeepLinkService _deepLinks = DeepLinkService();
  final PermissionService _permissions = PermissionService();

  Uri _initialUri = AppConfig.home;
  bool _booted = false;
  bool _showSplash = !SplashSession.completed;
  bool _fading = false;
  Timer? _revealTimeout;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: SirajColors.green,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    if (SplashSession.completed) {
      _splash.sequenceDone = true;
      _splash.webSettled = true;
      _splash.revealed = true;
    }
    unawaited(_boot());
  }

  Future<void> _boot() async {
    try {
      await _connectivity.start();
      await _deepLinks.start().timeout(const Duration(seconds: 2));
      _initialUri = _deepLinks.pending ?? AppConfig.home;
    } on Object {
      _initialUri = AppConfig.home;
    }
    if (mounted) setState(() => _booted = true);
  }

  void _onSplashSequenceComplete() {
    _splash.markSequenceDone();
    _revealTimeout ??= Timer(AppConfig.websiteRevealTimeout, () {
      _splash.markWebSettled();
      _tryReveal();
    });
    _tryReveal();
  }

  void _onWebsiteSettled() {
    _splash.markWebSettled();
    _tryReveal();
  }

  void _tryReveal() {
    if (!_splash.reveal()) return;
    _revealTimeout?.cancel();
    if (!mounted || !_showSplash) return;
    setState(() => _fading = true);
  }

  @override
  void dispose() {
    _revealTimeout?.cancel();
    _connectivity.dispose();
    _deepLinks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.applicationName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: SirajColors.emerald,
        ).copyWith(primary: SirajColors.emerald, surface: SirajColors.surface),
        scaffoldBackgroundColor: SirajColors.green,
      ),
      home: Scaffold(
        backgroundColor: SirajColors.green,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_booted)
              WebViewScreen(
                initialUri: _initialUri,
                connectivity: _connectivity,
                deepLinks: _deepLinks,
                permissions: _permissions,
                onWebsiteSettled: _onWebsiteSettled,
              ),
            if (_showSplash)
              AnimatedOpacity(
                opacity: _fading ? 0 : 1,
                duration: const Duration(milliseconds: 280),
                onEnd: () {
                  if (_fading && mounted) setState(() => _showSplash = false);
                },
                child: SplashScreen(
                  onSequenceComplete: _onSplashSequenceComplete,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
