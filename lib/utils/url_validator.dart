import '../config/webview_config.dart';

enum LinkDisposition { inApp, external, download, ignore, blocked }

class NavigationPlan {
  const NavigationPlan(this.disposition, this.uri, {this.rewritten = false});

  final LinkDisposition disposition;
  final Uri uri;

  /// True when an http URL was upgraded to https before loading.
  final bool rewritten;
}

/// Decides whether a URL stays in the WebView, leaves the app, or downloads.
abstract final class UrlValidator {
  static NavigationPlan plan(Uri raw) {
    final stripped = raw.userInfo.isEmpty ? raw : raw.replace(userInfo: '');
    final scheme = stripped.scheme.toLowerCase();

    if (scheme.isEmpty ||
        scheme == 'about' ||
        scheme == 'blob' ||
        scheme == 'data') {
      return NavigationPlan(LinkDisposition.inApp, stripped);
    }
    if (scheme == 'javascript' || scheme == 'file') {
      return NavigationPlan(LinkDisposition.ignore, stripped);
    }
    if (WebViewConfig.externalSchemes.contains(scheme)) {
      return NavigationPlan(LinkDisposition.external, stripped);
    }
    if (scheme != 'http' && scheme != 'https') {
      return NavigationPlan(LinkDisposition.external, stripped);
    }

    final secure = scheme == 'http'
        ? stripped.replace(scheme: 'https')
        : stripped;
    final rewritten = secure.scheme != stripped.scheme;

    if (_matchesRoot(secure, WebViewConfig.blockedCheckoutRoots)) {
      return NavigationPlan(
        LinkDisposition.blocked,
        secure,
        rewritten: rewritten,
      );
    }
    if (_looksLikeDownload(secure)) {
      return NavigationPlan(
        LinkDisposition.download,
        secure,
        rewritten: rewritten,
      );
    }
    if (isFirstParty(secure) || isTrustedSessionHost(secure)) {
      return NavigationPlan(
        LinkDisposition.inApp,
        secure,
        rewritten: rewritten,
      );
    }
    if (_isOAuthFlow(secure) &&
        _matchesRoot(secure, WebViewConfig.externalSocialRoots)) {
      return NavigationPlan(
        LinkDisposition.inApp,
        secure,
        rewritten: rewritten,
      );
    }
    return NavigationPlan(
      LinkDisposition.external,
      secure,
      rewritten: rewritten,
    );
  }

  static bool isFirstParty(Uri uri) {
    final host = _host(uri);
    if (host.isEmpty) return false;
    return host == WebViewConfig.firstPartyRoot ||
        host.endsWith('.${WebViewConfig.firstPartyRoot}');
  }

  static bool isTrustedSessionHost(Uri uri) {
    return _matchesRoot(uri, WebViewConfig.trustedSessionRoots);
  }

  static bool allowsDeviceMedia(Uri uri) {
    return isFirstParty(uri) || isTrustedSessionHost(uri);
  }

  static bool isSensitivePage(Uri uri) {
    if (!isFirstParty(uri)) return false;
    final path = uri.path.toLowerCase();
    for (final marker in WebViewConfig.sensitivePathMarkers) {
      if (path == marker || path.startsWith('$marker/')) return true;
    }
    return false;
  }

  static bool mayRequestLocation(Uri uri) {
    if (!isFirstParty(uri)) return false;
    final path = uri.path.toLowerCase();
    for (final marker in WebViewConfig.locationPathMarkers) {
      if (path.contains(marker)) return true;
    }
    return false;
  }

  static bool sameDocument(Uri a, Uri b) {
    return a.scheme == b.scheme &&
        a.host.toLowerCase() == b.host.toLowerCase() &&
        a.path == b.path &&
        a.query == b.query;
  }

  static bool _looksLikeDownload(Uri uri) {
    final ext = _extension(uri);
    if (WebViewConfig.inlineMediaExtensions.contains(ext)) return false;
    if (WebViewConfig.downloadExtensions.contains(ext)) return true;
    final path = uri.path.toLowerCase();
    if (path.contains('/download') ||
        path.contains('/export') ||
        path.contains('/attachment')) {
      return true;
    }
    final query = uri.query.toLowerCase();
    return query.contains('download=1') || query.contains('download=true');
  }

  static bool _isOAuthFlow(Uri uri) {
    final path = uri.path.toLowerCase();
    final query = uri.query.toLowerCase();
    return path.contains('/oauth') ||
        path.contains('/dialog/') ||
        path.contains('/signin') ||
        query.contains('redirect_uri=') ||
        query.contains('client_id=');
  }

  static bool _matchesRoot(Uri uri, List<String> roots) {
    final host = _host(uri);
    for (final root in roots) {
      if (host == root || host.endsWith('.$root')) return true;
    }
    return false;
  }

  static String _host(Uri uri) => uri.host.toLowerCase();

  static String _extension(Uri uri) {
    final last = uri.path.split('/').last.toLowerCase();
    final dot = last.lastIndexOf('.');
    if (dot <= 0 || dot == last.length - 1) return '';
    return last.substring(dot + 1);
  }
}
