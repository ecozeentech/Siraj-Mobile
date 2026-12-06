import 'dart:async';

import 'package:app_links/app_links.dart';

import '../utils/url_validator.dart';

/// Turns app links and the `sirajmuslim://` scheme into website URLs.
class DeepLinkService {
  DeepLinkService({AppLinks? links}) : _links = links ?? AppLinks();

  final AppLinks _links;
  final StreamController<Uri> _controller = StreamController<Uri>.broadcast();
  StreamSubscription<Uri>? _subscription;
  Uri? pending;

  Stream<Uri> get links => _controller.stream;

  Future<void> start() async {
    try {
      pending = normalize(await _links.getInitialLink());
    } on Object {
      pending = null;
    }
    _subscription = _links.uriLinkStream.listen((uri) {
      final normalized = normalize(uri);
      if (normalized != null && !_controller.isClosed) {
        _controller.add(normalized);
      }
    });
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }

  /// Accepts https links on the SIRAJ host and `sirajmuslim://` links.
  static Uri? normalize(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() == 'sirajmuslim') {
      final explicit = uri.queryParameters['url'];
      if (explicit != null) {
        final parsed = Uri.tryParse(explicit);
        if (parsed != null && UrlValidator.isFirstParty(parsed)) return parsed;
      }
      if (uri.host.isNotEmpty) {
        final rebuilt = Uri.parse('https://${uri.host}${uri.path}');
        if (UrlValidator.isFirstParty(rebuilt)) {
          return rebuilt.replace(query: uri.query);
        }
      }
      final path = uri.path.isEmpty ? '/' : uri.path;
      return Uri.parse('https://sirajmuslim.com$path');
    }
    if (UrlValidator.isFirstParty(uri)) return uri;
    return null;
  }
}
