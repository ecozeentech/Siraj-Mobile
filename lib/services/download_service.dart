import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../config/webview_config.dart';
import '../utils/download_names.dart';
import 'cookie_bridge.dart';

enum DownloadOutcome { saved, skipped, failed }

class DownloadResult {
  const DownloadResult(this.outcome, {this.path, this.message});

  final DownloadOutcome outcome;
  final String? path;
  final String? message;
}

class DownloadService {
  DownloadService(this._cookies);

  final CookieBridge _cookies;

  Future<DownloadResult> download(Uri uri, {bool skipWebPages = false}) async {
    final client = HttpClient();
    try {
      final response = await _send(client, uri);
      final status = response.statusCode;
      if (status >= 400) {
        await response.drain<void>();
        return DownloadResult(
          DownloadOutcome.failed,
          message: 'The file could not be downloaded ($status).',
        );
      }
      final type = response.headers.contentType?.mimeType ?? '';
      final disposition = response.headers.value('content-disposition');
      final attachment = (disposition ?? '').toLowerCase().contains(
        'attachment',
      );
      final webPage =
          type.contains('text/html') || type.contains('application/xhtml');
      if (skipWebPages && webPage && !attachment) {
        await response.drain<void>();
        return const DownloadResult(DownloadOutcome.skipped);
      }
      final length = response.contentLength;
      if (length > WebViewConfig.maxDownloadBytes) {
        await response.drain<void>();
        return const DownloadResult(
          DownloadOutcome.failed,
          message: 'That file is too large to download in the app.',
        );
      }
      final name = _name(uri, disposition);
      final file = await _destination(name);
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in response) {
        received += chunk.length;
        if (received > WebViewConfig.maxDownloadBytes) {
          await sink.close();
          if (file.existsSync()) await file.delete();
          return const DownloadResult(
            DownloadOutcome.failed,
            message: 'That file is too large to download in the app.',
          );
        }
        sink.add(chunk);
      }
      await sink.close();
      return DownloadResult(DownloadOutcome.saved, path: file.path);
    } on Object {
      return const DownloadResult(
        DownloadOutcome.failed,
        message: 'The file could not be downloaded.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<DownloadResult> saveIfNotWebPage(Uri uri) {
    return download(uri, skipWebPages: true);
  }

  Future<HttpClientResponse> _send(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    request.followRedirects = true;
    final cookie = await _cookies.headerFor(uri);
    if (cookie != null) {
      request.headers.set(HttpHeaders.cookieHeader, cookie);
    }
    return request.close();
  }

  String _name(Uri uri, String? disposition) {
    final fromHeader = DownloadNames.fromContentDisposition(disposition);
    if (fromHeader.isNotEmpty) return fromHeader;
    return DownloadNames.fromUri(uri);
  }

  Future<File> _destination(String name) async {
    Directory directory;
    try {
      directory =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    } on Object {
      directory = await getApplicationDocumentsDirectory();
    }
    final folder = Directory('${directory.path}/SIRAJ');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    var file = File('${folder.path}/$name');
    if (file.existsSync()) {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final dot = name.lastIndexOf('.');
      final next = dot > 0
          ? '${name.substring(0, dot)}-$stamp${name.substring(dot)}'
          : '$name-$stamp';
      file = File('${folder.path}/$next');
    }
    return file;
  }
}
