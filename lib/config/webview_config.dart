/// Navigation policy for the SIRAJ WebView.
///
/// First-party pages stay inside the app. Payment and authentication hosts
/// also stay inside so a redirect can return to the SIRAJ session. Everything
/// else leaves the WebView.
abstract final class WebViewConfig {
  static const firstPartyRoot = 'sirajmuslim.com';

  /// Hosts that must remain in the WebView so cookies and return URLs work.
  /// Subdomains are included by [isTrustedSessionHost].
  static const trustedSessionRoots = <String>[
    'paypal.com',
    'flutterwave.com',
    'ravepay.co',
    'razorpay.com',
    'squareup.com',
    'square.site',
    'mollie.com',
    'paddle.com',
    'lemonsqueezy.com',
    'pay.google.com',
    'payments.google.com',
    'accounts.google.com',
    'appleid.apple.com',
  ];

  /// Digital subscriptions in the app must use the store, not a website checkout.
  static const blockedCheckoutRoots = <String>['paystack.com', 'stripe.com'];

  static const externalSocialRoots = <String>[
    'instagram.com',
    'twitter.com',
    'x.com',
    'tiktok.com',
    'youtube.com',
    'youtu.be',
    't.me',
    'telegram.me',
    'telegram.org',
    'linkedin.com',
    'facebook.com',
    'fb.com',
    'fb.me',
    'snapchat.com',
    'wa.me',
    'whatsapp.com',
    'api.whatsapp.com',
    'chat.whatsapp.com',
    'play.google.com',
    'apps.apple.com',
    'itunes.apple.com',
    'maps.google.com',
    'maps.apple.com',
    'openstreetmap.org',
    'goo.gl',
  ];

  static const externalSchemes = <String>{
    'tel',
    'mailto',
    'sms',
    'smsto',
    'geo',
    'whatsapp',
    'intent',
    'market',
    'itms-apps',
    'itms',
    'maps',
    'comgooglemaps',
  };

  static const downloadExtensions = <String>{
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'zip',
    'rar',
    '7z',
    'csv',
    'txt',
    'epub',
    'rtf',
  };

  /// Media the website plays inside the page. These are not forced downloads.
  static const inlineMediaExtensions = <String>{
    'mp3',
    'm4a',
    'aac',
    'ogg',
    'wav',
    'mp4',
    'webm',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'svg',
  };

  static const sensitivePathMarkers = <String>[
    '/login',
    '/register',
    '/forgot-password',
    '/reset-password',
    '/contact',
    '/pricing',
    '/checkout',
    '/payment',
    '/billing',
    '/subscribe',
    '/app/settings',
    '/app/profile',
    '/app/family',
  ];

  static const locationPathMarkers = <String>[
    'prayer',
    'qibla',
    'event',
    'directory',
    'location',
    'nearby',
  ];

  static const shareChannel = 'SirajShare';

  static const maxDownloadBytes = 200 * 1024 * 1024;

  /// Installed only on first-party documents. Native share is preferred.
  /// The bridge is used when the WebView has no working Web Share API.
  /// Blank-target links are folded into the same document so they hit the
  /// navigation policy instead of a second window the plugin cannot host.
  static const firstPartyScript = r'''
(function() {
  if (window.__sirajNativeReady) return;
  window.__sirajNativeReady = true;
  document.addEventListener('click', function(event) {
    var node = event.target;
    if (!node || !node.closest) return;
    var link = node.closest('a[target="_blank"]');
    if (!link) return;
    link.removeAttribute('target');
  }, true);
  var nativeShare = typeof navigator.share === 'function' ? navigator.share.bind(navigator) : null;
  navigator.share = function(data) {
    data = data || {};
    var payload = JSON.stringify({
      title: String(data.title || '').slice(0, 300),
      text: String(data.text || '').slice(0, 500),
      url: String(data.url || '').slice(0, 500)
    });
    function bridge() {
      if (!window.SirajShare || !window.SirajShare.postMessage) {
        return Promise.reject(new Error('unavailable'));
      }
      window.SirajShare.postMessage(payload);
      return Promise.resolve();
    }
    if (!nativeShare) return bridge();
    return nativeShare(data).catch(function(error) {
      if (error && error.name === 'AbortError') return Promise.reject(error);
      return bridge();
    });
  };
})();
''';
}
