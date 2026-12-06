/// Safe file names for downloads. Query strings and path segments are never
/// used as directory traversal.
abstract final class DownloadNames {
  static String fromContentDisposition(String? header) {
    if (header == null || header.isEmpty) return '';
    final encoded = RegExp(
      r"filename\*=UTF-8''([^;]+)",
      caseSensitive: false,
    ).firstMatch(header);
    if (encoded != null) {
      return sanitize(Uri.decodeFull(encoded.group(1)!.trim()));
    }
    final quoted = RegExp(
      r'filename="([^"]+)"',
      caseSensitive: false,
    ).firstMatch(header);
    if (quoted != null) return sanitize(quoted.group(1)!);
    final plain = RegExp(
      r'filename=([^;]+)',
      caseSensitive: false,
    ).firstMatch(header);
    if (plain != null) return sanitize(plain.group(1)!.trim());
    return '';
  }

  static String fromUri(Uri uri) {
    final last = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    final cleaned = sanitize(last);
    if (cleaned.isEmpty || !cleaned.contains('.')) return 'siraj-download';
    return cleaned;
  }

  static String sanitize(String raw) {
    var name = raw.split(RegExp(r'[\\/]')).last.trim();
    name = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    name = name.replaceAll(RegExp(r'_+'), '_');
    if (name.startsWith('.')) name = name.replaceFirst(RegExp(r'^\.+'), '');
    if (name.isEmpty || name == '.' || name == '..') return '';
    if (name.length > 120) name = name.substring(name.length - 120);
    return name;
  }
}
