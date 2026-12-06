import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/connectivity_service.dart';
import '../services/cookie_bridge.dart';
import '../services/deep_link_service.dart';
import '../services/download_service.dart';
import '../services/file_chooser.dart';
import '../services/navigation_service.dart';
import '../services/permission_service.dart';
import '../services/webview_service.dart';
import '../utils/app_constants.dart';
import '../utils/error_classifier.dart';
import 'offline_screen.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_overlay.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({
    super.key,
    required this.initialUri,
    required this.connectivity,
    required this.deepLinks,
    required this.permissions,
    required this.onWebsiteSettled,
  });

  final Uri initialUri;
  final ConnectivityService connectivity;
  final DeepLinkService deepLinks;
  final PermissionService permissions;
  final VoidCallback onWebsiteSettled;

  @override
  State<WebViewScreen> createState() => WebViewScreenState();
}

class WebViewScreenState extends State<WebViewScreen>
    with WidgetsBindingObserver {
  late final WebViewService _service;
  StreamSubscription<Uri>? _links;
  Timer? _loadingTimer;
  PageFailure? _failure;
  int _generation = 0;
  int? _failedGeneration;
  bool _loading = false;
  bool _showLoading = false;
  bool _hasDocument = false;
  bool _exitVisible = false;
  bool _online = true;
  Widget? _fullscreen;
  VoidCallback? _hideFullscreen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _online = widget.connectivity.online.value;
    widget.connectivity.online.addListener(_onConnectivity);
    _service = WebViewService(
      permissions: widget.permissions,
      downloads: DownloadService(CookieBridge()),
      files: FileChooser(),
      hooks: WebViewHooks(
        onSettled: widget.onWebsiteSettled,
        onPageStarted: _onPageStarted,
        onPageFinished: _onPageFinished,
        onFailure: _onFailure,
        onNotice: _notice,
        onDownload: _onDownload,
        onEnterFullscreen: (view, hide) {
          if (!mounted) return;
          setState(() {
            _fullscreen = view;
            _hideFullscreen = hide;
          });
        },
        onExitFullscreen: () {
          if (!mounted) return;
          setState(() {
            _fullscreen = null;
            _hideFullscreen = null;
          });
        },
        onAlert: (message) async {
          await _dialog(message, confirm: false);
        },
        onConfirm: (message) => _dialog(message, confirm: true),
        onPrompt: _prompt,
      ),
    );
    unawaited(_service.start(widget.initialUri));
    _links = widget.deepLinks.links.listen((uri) {
      unawaited(_service.load(uri));
    });
  }

  void _onPageStarted(String url) {
    _generation += 1;
    _loadingTimer?.cancel();
    _loading = true;
    _showLoading = false;
    final generation = _generation;
    _loadingTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted || generation != _generation || !_loading) return;
      setState(() => _showLoading = true);
    });
    if (mounted) setState(() {});
  }

  void _onPageFinished(String url) {
    if (_failedGeneration == _generation) return;
    _loading = false;
    _showLoading = false;
    _hasDocument = true;
    _loadingTimer?.cancel();
    if (!mounted) return;
    setState(() => _failure = null);
  }

  void _onFailure(PageFailure failure) {
    if (failure.kind == FailureKind.cancelled) return;
    _failedGeneration = _generation;
    _loading = false;
    _showLoading = false;
    _loadingTimer?.cancel();
    if (!mounted) return;
    setState(() => _failure = failure);
  }

  void _onConnectivity() {
    final online = widget.connectivity.online.value;
    final wasOffline = _failure?.kind == FailureKind.offline;
    _online = online;
    if (online && wasOffline) unawaited(_retry());
    if (mounted) setState(() {});
  }

  Future<void> _retry() async {
    _failedGeneration = null;
    _failure = null;
    _loading = true;
    if (mounted) setState(() {});
    try {
      await _service.reload();
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failure = PageFailure(
          kind: _online ? FailureKind.connection : FailureKind.offline,
          url: _service.currentUri?.toString() ?? '',
        );
      });
    }
  }

  Future<void> handleSystemBack() async {
    if (_hideFullscreen != null) {
      _hideFullscreen!.call();
      return;
    }
    final canGoBack = await _service.canGoBack();
    final plan = NavigationService.planBack(
      canGoBack: canGoBack,
      url: _service.currentUri,
    );
    if (plan.goBack) {
      await _service.goBack();
      return;
    }
    if (_exitVisible || !mounted) return;
    _exitVisible = true;
    final leave = await _confirmExit(plan.prompt ?? ExitPrompt.standard);
    _exitVisible = false;
    if (leave && mounted) SystemNavigator.pop();
  }

  Future<bool> _confirmExit(ExitPrompt prompt) async {
    final unsaved = prompt == ExitPrompt.unsavedChanges;
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(unsaved ? 'Leave this page?' : 'Close SIRAJ MUSLIM?'),
          content: Text(
            unsaved
                ? 'Unsaved changes may be lost.'
                : 'You can open the app again whenever you want.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave'),
            ),
          ],
        );
      },
    );
    return leave ?? false;
  }

  Future<void> _backFromError() async {
    if (await _service.canGoBack()) {
      _failedGeneration = null;
      if (mounted) setState(() => _failure = null);
      await _service.goBack();
    }
  }

  Future<bool> _dialog(String message, {required bool confirm}) async {
    if (!mounted) return false;
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: Text(message),
          actions: [
            if (confirm)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirm ? 'OK' : 'Close'),
            ),
          ],
        );
      },
    );
    return answer ?? false;
  }

  Future<String> _prompt(String message, String defaultText) async {
    if (!mounted) return defaultText;
    final controller = TextEditingController(text: defaultText);
    final value = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message),
              const SizedBox(height: 12),
              TextField(controller: controller),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return value ?? defaultText;
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _onDownload(DownloadResult result) {
    if (!mounted || result.outcome == DownloadOutcome.skipped) return;
    if (result.outcome == DownloadOutcome.saved && result.path != null) {
      final path = result.path!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Download saved'),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () {
              unawaited(
                SharePlus.instance.share(ShareParams(files: [XFile(path)])),
              );
            },
          ),
        ),
      );
      return;
    }
    _notice(result.message ?? 'The file could not be downloaded.');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.connectivity.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.connectivity.online.removeListener(_onConnectivity);
    _links?.cancel();
    _loadingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    final showOffline = failure?.kind == FailureKind.offline;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(handleSystemBack());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: SirajColors.green,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: SirajColors.green,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: SirajColors.surface,
          body: Stack(
            children: [
              SafeArea(child: WebViewWidget(controller: _service.controller)),
              if (showOffline)
                Positioned.fill(child: OfflineScreen(onRetry: _retry)),
              if (!showOffline && failure != null)
                Positioned.fill(
                  child: ErrorView(
                    failure: failure,
                    onRetry: _retry,
                    onBack: () => unawaited(_backFromError()),
                  ),
                ),
              if (_showLoading && failure == null)
                const Positioned.fill(child: LoadingOverlay()),
              if (!_online && failure == null && _hasDocument)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _OfflineBanner(),
                ),
              if (_fullscreen != null) Positioned.fill(child: _fullscreen!),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SirajColors.green,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: const [
              Icon(Icons.wifi_off, color: SirajColors.gold, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No internet connection',
                  style: TextStyle(
                    color: SirajColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
