enum FailureKind { offline, connection, tls, website, cancelled, unknown }

class PageFailure {
  const PageFailure({required this.kind, required this.url});

  final FailureKind kind;
  final String url;

  String get title {
    switch (kind) {
      case FailureKind.offline:
        return 'No internet connection';
      case FailureKind.connection:
        return 'SIRAJ MUSLIM is unreachable';
      case FailureKind.tls:
        return 'Secure connection failed';
      case FailureKind.website:
        return 'SIRAJ MUSLIM could not open this page';
      case FailureKind.cancelled:
      case FailureKind.unknown:
        return 'This page could not be opened';
    }
  }

  String get message {
    switch (kind) {
      case FailureKind.offline:
        return 'An internet connection is required to load SIRAJ MUSLIM. '
            'Check your connection and try again.';
      case FailureKind.connection:
        return 'The phone appears to be online, but sirajmuslim.com did not '
            'respond. This is a connection problem, not a problem with your account.';
      case FailureKind.tls:
        return 'The secure connection to this site could not be verified. '
            'The page was not opened.';
      case FailureKind.website:
        return 'The website returned an error. Nothing on your phone caused it. '
            'You can try the page again.';
      case FailureKind.cancelled:
        return '';
      case FailureKind.unknown:
        return 'The page did not finish loading. You can try again.';
    }
  }
}

/// Separates a lost connection from an HTTP error on the website.
abstract final class ErrorClassifier {
  static FailureKind classify({
    String? errorTypeName,
    String? description,
    int? errorCode,
    bool deviceOffline = false,
    int? httpStatus,
  }) {
    if (httpStatus != null) {
      if (httpStatus >= 500 || httpStatus == 408) {
        return httpStatus == 408 ? FailureKind.connection : FailureKind.website;
      }
      return FailureKind.unknown;
    }

    final text = (description ?? '').toUpperCase();
    final type = (errorTypeName ?? '').toLowerCase();

    if (_isCancelled(text, errorCode, type)) return FailureKind.cancelled;
    if (_isTls(text, type)) return FailureKind.tls;
    if (deviceOffline || _isOffline(text, errorCode)) {
      return FailureKind.offline;
    }
    if (_isConnection(text, type)) return FailureKind.connection;
    if (type == 'redirectloop' || text.contains('ERR_TOO_MANY_REDIRECTS')) {
      return FailureKind.website;
    }
    return FailureKind.unknown;
  }

  static bool _isCancelled(String text, int? code, String type) {
    return text.contains('ERR_ABORTED') ||
        text.contains('ERR_CANCELLED') ||
        code == -999 ||
        type == 'unsupportedscheme';
  }

  static bool _isTls(String text, String type) {
    return type == 'failedsslhandshake' ||
        text.contains('ERR_CERT') ||
        text.contains('ERR_SSL') ||
        codeIs(text, -1200) ||
        codeIs(text, -1202);
  }

  static bool _isOffline(String text, int? code) {
    return text.contains('ERR_INTERNET_DISCONNECTED') ||
        text.contains('ERR_NETWORK_CHANGED') ||
        code == -1009 ||
        code == -1005;
  }

  static bool _isConnection(String text, String type) {
    return type == 'hostlookup' ||
        type == 'connect' ||
        type == 'timeout' ||
        type == 'io' ||
        text.contains('ERR_NAME_NOT_RESOLVED') ||
        text.contains('ERR_CONNECTION') ||
        text.contains('ERR_ADDRESS_UNREACHABLE') ||
        text.contains('ERR_TIMED_OUT') ||
        codeIs(text, -1001) ||
        codeIs(text, -1003) ||
        codeIs(text, -1004);
  }

  static bool codeIs(String text, int code) => text.contains('$code');
}
