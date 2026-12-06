import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Answers an Android WebView file-chooser request.
class FileChooser {
  FileChooser({ImagePicker? images}) : _images = images ?? ImagePicker();

  final ImagePicker _images;

  Future<List<String>> choose(FileSelectorParams params) async {
    try {
      if (params.mode == FileSelectorMode.save) return const [];
      if (params.isCaptureEnabled) {
        final captured = await _capture(params.acceptTypes);
        if (captured != null) return [captured];
        if (_captureOnly(params.acceptTypes)) return const [];
      }
      final multiple = params.mode == FileSelectorMode.openMultiple;
      final selection = _selection(params.acceptTypes);
      final files = multiple
          ? await FilePicker.pickFiles(
              type: selection.type,
              allowedExtensions: selection.extensions,
            )
          : await _one(selection);
      return [
        for (final file in files)
          if (file.uri.toString().isNotEmpty) file.uri.toString(),
      ];
    } on Object {
      return const [];
    }
  }

  Future<List<PlatformFile>> _one(_Selection selection) async {
    final file = await FilePicker.pickFile(
      type: selection.type,
      allowedExtensions: selection.extensions,
    );
    if (file == null) return const [];
    return [file];
  }

  Future<String?> _capture(List<String> acceptTypes) async {
    if (_isVideo(acceptTypes)) {
      final video = await _images.pickVideo(source: ImageSource.camera);
      return video == null ? null : Uri.file(video.path).toString();
    }
    if (_isImage(acceptTypes) || acceptTypes.isEmpty) {
      final photo = await _images.pickImage(source: ImageSource.camera);
      return photo == null ? null : Uri.file(photo.path).toString();
    }
    return null;
  }

  bool _captureOnly(List<String> acceptTypes) {
    return acceptTypes.isEmpty ||
        _isImage(acceptTypes) ||
        _isVideo(acceptTypes);
  }

  _Selection _selection(List<String> acceptTypes) {
    if (acceptTypes.isEmpty || acceptTypes.any((type) => type == '*/*')) {
      return const _Selection(FileType.any);
    }
    if (_isImage(acceptTypes)) return const _Selection(FileType.image);
    if (_isVideo(acceptTypes)) return const _Selection(FileType.video);
    final extensions = <String>[];
    for (final type in acceptTypes) {
      final value = type.toLowerCase().trim();
      if (value.startsWith('.')) {
        extensions.add(value.substring(1));
      } else if (value.contains('/') && !value.endsWith('/*')) {
        final subtype = value.split('/').last;
        if (subtype.isNotEmpty && !subtype.contains('*')) {
          extensions.add(subtype);
        }
      }
    }
    if (extensions.isEmpty) return const _Selection(FileType.any);
    return _Selection(FileType.custom, extensions);
  }

  bool _isImage(List<String> types) => _all(types, const [
    'image/',
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.heic',
  ]);

  bool _isVideo(List<String> types) =>
      _all(types, const ['video/', '.mp4', '.mov', '.webm']);

  bool _all(List<String> types, List<String> prefixes) {
    if (types.isEmpty) return false;
    return types.every((type) {
      final value = type.toLowerCase();
      return prefixes.any(value.startsWith) || prefixes.contains(value);
    });
  }
}

class _Selection {
  const _Selection(this.type, [this.extensions]);

  final FileType type;
  final List<String>? extensions;
}
