import 'package:flutter/services.dart';

import '../utils/app_constants.dart';

/// Reads the WebView cookie jar, including HttpOnly session cookies.
class CookieBridge {
  CookieBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(AppChannels.cookies);

  final MethodChannel _channel;

  Future<String?> headerFor(Uri uri) async {
    try {
      final header = await _channel.invokeMethod<String>('getCookieHeader', {
        'url': uri.toString(),
      });
      if (header == null || header.trim().isEmpty) return null;
      return header;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
