import 'dart:typed_data';

/// A file the user chose, read into memory once. Nothing here touches disk.
class PickedFile {
  const PickedFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });

  final String name;
  final Uint8List bytes;
  final String mimeType;

  int get size => bytes.length;
}

/// What a picker accepts: file kinds, extensions and the largest size.
class FileRule {
  const FileRule({
    required this.label,
    required this.extensions,
    required this.maxBytes,
    this.image = false,
  });

  /// Shown to the user, for example "JPEG, PNG, WebP or GIF".
  final String label;
  final List<String> extensions;
  final int maxBytes;

  /// Opens the photo library rather than the file browser.
  final bool image;

  /// The admin API's picture upload: up to 4 MB.
  static const picture = FileRule(
    label: 'JPEG, PNG, WebP or GIF',
    extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
    maxBytes: 4 * 1024 * 1024,
    image: true,
  );

  /// The directory import: a CSV of districts and areas up to 1 MB.
  static const directoryCsv = FileRule(
    label: 'CSV',
    extensions: ['csv'],
    maxBytes: 1024 * 1024,
  );

  /// A Firebase service-account key: one JSON file up to 32 KB.
  static const serviceAccountJson = FileRule(
    label: 'JSON',
    extensions: ['json'],
    maxBytes: 32 * 1024,
  );

  /// Null when [name] and [size] fit, else the reason in words.
  String? check(String name, int size) {
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
    if (!extensions.contains(ext)) return 'Choose a $label file.';
    if (size > maxBytes) {
      return 'The file is ${formatBytes(size)}; the limit is ${formatBytes(maxBytes)}.';
    }
    return null;
  }

  String mimeFor(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'json' => 'application/json',
      'csv' => 'text/csv',
      _ => 'application/octet-stream',
    };
  }
}

/// 1536 -> "1.5 KB".
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${_trim(kb)} KB';
  return '${_trim(kb / 1024)} MB';
}

String _trim(double v) => v >= 10 || v == v.roundToDouble()
    ? v.round().toString()
    : v.toStringAsFixed(1);
