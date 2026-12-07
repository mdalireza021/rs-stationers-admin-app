import 'dart:typed_data';

/// A file produced by the server for the user to keep (a CSV export).
class ExportedFile {
  const ExportedFile({
    required this.bytes,
    required this.name,
    required this.mimeType,
  });
  final Uint8List bytes;
  final String name;
  final String mimeType;
}
