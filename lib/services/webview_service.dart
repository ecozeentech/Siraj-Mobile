import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../config/app_config.dart';
import '../config/webview_config.dart';
import '../utils/app_constants.dart';
import '../utils/error_classifier.dart';
import '../utils/url_validator.dart';
import 'download_service.dart';
import 'file_chooser.dart';
import 'navigation_service.dart';
import 'permission_service.dart';
import 'store_billing_service.dart';

class WebViewHooks {
  WebViewHooks({
    required this.onSettled,
    required this.onPageStarted,
    required this.onPageFinished,
    required this.onFailure,
    required this.onNotice,
    required this.onDownload,
    this.onEnterFullscreen,
    this.onExitFullscreen,
    this.onAlert,
    this.onConfirm,
    this.onPrompt,
  });

  final VoidCallback onSettled;
  final void Function(String url) onPageStarted;
  final void Function(String url) onPageFinished;
  final void Function(PageFailure failure) onFailure;
  final void Function(String message) onNotice;
  final void Function(DownloadResult result) onDownload;
  final void Function(Widget widget, VoidCallback hide)? onEnterFullscreen;
  final VoidCallback? onExitFullscreen;
  final Future<void> Function(String message)? onAlert;
  final Future<bool> Function(String message)? onConfirm;
  final Future<String> Function(String message, String defaultText)? onPrompt;
}

class WebViewService {
  WebViewService({
    required this.hooks,
    required this.permissions,
    required this.downloads,
    required this.files,
  }) {
    controller = WebViewController(onPermissionRequest: _onPermission);
  }

  final WebViewHooks hooks;
  final PermissionService permissions;
  final DownloadService downloads;
  final FileChooser files;
  late final WebViewController controller;
  final StoreBillingService billing = StoreBillingService();

  Uri? currentUri;
  bool _settled = false;
  bool _shareReady = false;
  Uri? _selfLoad;
  final Map<String, DateTime> _recent = {};

  Future<void> start(Uri initial) async {
    if (kDebugMode && Platform.isAndroid) {
      await AndroidWebViewController.enableDebugging(true);
    }
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setBackgroundColor(SirajColors.surface);
    await _applyUserAgent();
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _onNavigation,
        onPageStarted: (url) {
          currentUri = Uri.tryParse(url);
          hooks.onPageStarted(url);
        },
        onPageFinished: (url) {
          currentUri = Uri.tryParse(url) ?? currentUri;
          hooks.onPageFinished(url);
          unawaited(_afterPage(url));
          _settle();
        },
        onWebResourceError: _onResourceError,
        onHttpError: _onHttpError,
        onUrlChange: (change) {
          final url = change.url;
          if (url != null) currentUri = Uri.tryParse(url) ?? currentUri;
        },
      ),
    );
    await controller.setOnJavaScriptAlertDialog((request) async {
      final alert = hooks.onAlert;
      if (alert != null) await alert(request.message);
    });
    await controller.setOnJavaScriptConfirmDialog((request) async {
      final confirm = hooks.onConfirm;
      if (confirm == null) return false;
      return confirm(request.message);
    });
    await controller.setOnJavaScriptTextInputDialog((request) async {
      final prompt = hooks.onPrompt;
      final fallback = request.defaultText ?? '';
      if (prompt == null) return fallback;
      return prompt(request.message, fallback);
    });
    await _configurePlatform();
    await controller.addJavaScriptChannel(
      WebViewConfig.shareChannel,
      onMessageReceived: _onShareMessage,
    );
    await controller.addJavaScriptChannel(
      'SirajBilling',
      onMessageReceived: (message) {
        unawaited(billing.onMessage(message.message));
      },
    );
    await billing.start(controller);
    _shareReady = true;
    await controller.loadRequest(initial);
  }

  Future<void> load(Uri uri) async {
    final plan = UrlValidator.plan(uri);
    if (plan.disposition == LinkDisposition.external) {
      final opened = await NavigationService.openExternal(plan.uri);
      if (!opened) hooks.onNotice('That link could not be opened.');
      return;
    }
    if (plan.disposition == LinkDisposition.ignore) return;
    if (plan.disposition == LinkDisposition.blocked) {
      hooks.onNotice(
        'Subscriptions in the app are purchased through the store.',
      );
      return;
    }
    _selfLoad = plan.uri;
    await controller.loadRequest(plan.uri);
  }

  Future<bool> canGoBack() => controller.canGoBack();

  Future<void> goBack() => controller.goBack();

  Future<void> reload() => controller.reload();

  Future<void> _configurePlatform() async {
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setUseWideViewPort(true);
      await platform.setMediaPlaybackRequiresUserGesture(false);
      await platform.setMixedContentMode(MixedContentMode.neverAllow);
      await platform.setAllowFileAccess(true);
      await platform.setAllowContentAccess(true);
      await platform.setGeolocationEnabled(true);
      await platform.setTextZoom(100);
      final cookies = WebViewCookieManager().platform;
      if (cookies is AndroidWebViewCookieManager) {
        await cookies.setAcceptThirdPartyCookies(platform, true);
      }
      await platform.setOnShowFileSelector(files.choose);
      await platform.setGeolocationPermissionsPromptCallbacks(
        onShowPrompt: (request) async {
          final origin = Uri.tryParse(request.origin);
          if (origin == null || !UrlValidator.isFirstParty(origin)) {
            return const GeolocationPermissionsResponse(
              allow: false,
              retain: false,
            );
          }
          final allow = await permissions.ensureLocation();
          return GeolocationPermissionsResponse(allow: allow, retain: allow);
        },
      );
      await platform.setCustomWidgetCallbacks(
        onShowCustomWidget: (widget, hide) {
          hooks.onEnterFullscreen?.call(widget, hide);
        },
        onHideCustomWidget: () => hooks.onExitFullscreen?.call(),
      );
      await _enablePayment(platform);
    }
    if (platform is WebKitWebViewController) {
      await platform.setAllowsBackForwardNavigationGestures(true);
      if (kDebugMode) await platform.setInspectable(true);
    }
  }

  Future<void> _enablePayment(AndroidWebViewController platform) async {
    try {
      final supported = await platform.isWebViewFeatureSupported(
        WebViewFeatureType.paymentRequest,
      );
      if (supported) await platform.setPaymentRequestEnabled(true);
    } on Object {
      // Payment Request is optional. Card checkout still loads in the page.
    }
    try {
      final webAuth = await platform.isWebViewFeatureSupported(
        WebViewFeatureType.webAuthentication,
      );
      if (webAuth) {
        await platform.setWebAuthenticationSupport(
          WebAuthenticationSupport.forBrowser,
        );
      }
    } on Object {
      // Passkeys stay unavailable until the device WebView supports them.
    }
  }

  Future<void> _applyUserAgent() async {
    final current = await controller.getUserAgent();
    final base = (current == null || current.trim().isEmpty)
        ? 'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
              '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'
        : current.trim();
    final platform = Platform.isIOS ? 'ios' : 'android';
    final token = '${AppConfig.userAgentToken} ($platform)';
    final stripped = base
        .replaceAll(
          RegExp(r'\s*SIRAJMuslimApp/[\d.]+( \((android|ios)\))?'),
          '',
        )
        .trim();
    if (stripped.endsWith(token) || base.endsWith(token)) return;
    await controller.setUserAgent('$stripped $token');
  }

  FutureOr<NavigationDecision> _onNavigation(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    final plan = UrlValidator.plan(uri);

    if (_selfLoad != null && UrlValidator.sameDocument(_selfLoad!, plan.uri)) {
      _selfLoad = null;
      return NavigationDecision.navigate;
    }

    switch (plan.disposition) {
      case LinkDisposition.ignore:
      case LinkDisposition.blocked:
        if (plan.disposition == LinkDisposition.blocked) {
          hooks.onNotice(
            'Subscriptions in the app are purchased through the store.',
          );
        }
        return NavigationDecision.prevent;
      case LinkDisposition.external:
        unawaited(_open(plan.uri));
        return NavigationDecision.prevent;
      case LinkDisposition.download:
        unawaited(_download(plan.uri, announce: true));
        return NavigationDecision.prevent;
      case LinkDisposition.inApp:
        if (_isDuplicate(plan.uri)) {
          unawaited(_download(plan.uri, announce: false, skipWebPages: true));
          return NavigationDecision.prevent;
        }
        if (plan.rewritten) {
          _selfLoad = plan.uri;
          unawaited(controller.loadRequest(plan.uri));
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
    }
  }

  bool _isDuplicate(Uri uri) {
    final key = uri.toString();
    final now = DateTime.now();
    final previous = _recent[key];
    _recent[key] = now;
    if (_recent.length > 40) {
      _recent.removeWhere(
        (_, seen) => now.difference(seen) > const Duration(seconds: 5),
      );
    }
    if (previous == null) return false;
    return now.difference(previous) < const Duration(milliseconds: 1200);
  }

  Future<void> _open(Uri uri) async {
    final opened = await NavigationService.openExternal(uri);
    if (!opened) hooks.onNotice('That link could not be opened.');
  }

  Future<void> _download(
    Uri uri, {
    required bool announce,
    bool skipWebPages = false,
  }) async {
    if (announce) hooks.onNotice('Downloading…');
    final result = skipWebPages
        ? await downloads.saveIfNotWebPage(uri)
        : await downloads.download(uri);
    if (result.outcome == DownloadOutcome.skipped) return;
    hooks.onDownload(result);
  }

  void _onResourceError(WebResourceError error) {
    if (error.isForMainFrame == false) return;
    final url = error.url ?? currentUri?.toString() ?? '';
    if (error.isForMainFrame != true && !_matchesDocument(url)) return;
    final kind = ErrorClassifier.classify(
      errorTypeName: error.errorType?.name,
      description: error.description,
      errorCode: error.errorCode,
    );
    if (kind == FailureKind.cancelled ||
        kind == FailureKind.unknown && error.isForMainFrame != true) {
      return;
    }
    _emitFailure(kind, url);
  }

  void _onHttpError(HttpResponseError error) {
    final status = error.response?.statusCode;
    if (status == null || (status < 500 && status != 408)) return;
    final url = error.request?.uri.toString() ?? currentUri?.toString() ?? '';
    if (!_matchesDocument(url)) return;
    _emitFailure(ErrorClassifier.classify(httpStatus: status), url);
  }

  bool _matchesDocument(String url) {
    final current = currentUri;
    final next = Uri.tryParse(url);
    if (current == null || next == null) return false;
    return current.scheme == next.scheme &&
        current.host.toLowerCase() == next.host.toLowerCase() &&
        current.path == next.path;
  }

  void _emitFailure(FailureKind kind, String url) {
    if (kind == FailureKind.cancelled) return;
    hooks.onFailure(PageFailure(kind: kind, url: url));
    _settle();
  }

  Future<void> _afterPage(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !UrlValidator.isFirstParty(uri)) return;
    if (_shareReady) {
      try {
        await controller.runJavaScript(WebViewConfig.firstPartyScript);
        await billing.publishPrices(uri);
      } on Object {
        // The document can be replaced before the script runs.
      }
    }
    if (Platform.isIOS && UrlValidator.mayRequestLocation(uri)) {
      await permissions.prepareLocationForWebsite();
    }
  }

  void _onShareMessage(JavaScriptMessage message) {
    final current = currentUri;
    if (current == null || !UrlValidator.isFirstParty(current)) return;
    try {
      final decoded = jsonDecode(message.message);
      if (decoded is! Map) return;
      final title = _clip(decoded['title']);
      final text = _clip(decoded['text']);
      final shared = _httpUrl(_clip(decoded['url']));
      final body = [
        title,
        text,
        shared,
      ].where((part) => part.isNotEmpty).join('\n');
      if (body.isEmpty) return;
      unawaited(
        SharePlus.instance.share(
          ShareParams(text: body, subject: title.isEmpty ? null : title),
        ),
      );
    } on Object {
      // Ignore malformed share payloads from the page.
    }
  }

  Future<void> _onPermission(WebViewPermissionRequest request) async {
    final current = currentUri;
    final allowed = current != null && UrlValidator.allowsDeviceMedia(current);
    final supported = request.types.every(
      (type) =>
          type == WebViewPermissionResourceType.camera ||
          type == WebViewPermissionResourceType.microphone,
    );
    if (!allowed || !supported) {
      await request.deny();
      return;
    }
    final granted = await permissions.ensureWebTypes(request.types);
    if (granted) {
      await request.grant();
    } else {
      await request.deny();
    }
  }

  void _settle() {
    if (_settled) return;
    _settled = true;
    hooks.onSettled();
  }

  String _clip(Object? value) {
    final text = value is String ? value.trim() : '';
    if (text.length <= 500) return text;
    return text.substring(0, 500);
  }

  String _httpUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return '';
    if (uri.scheme != 'https' && uri.scheme != 'http') return '';
    return value;
  }
}
