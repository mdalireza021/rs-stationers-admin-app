import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/file_services.dart';

/// [FileSaver] using a temporary file and `share_plus`, so no storage
/// permission is needed.
class FileSaverImpl implements FileSaver {
  const FileSaverImpl({
    this.temporaryDirectory = getTemporaryDirectory,
    this.shareSheet,
  });

  final Future<Directory> Function() temporaryDirectory;

  /// Replaces the platform share sheet in tests.
  final Future<ShareResult> Function(ShareParams params)? shareSheet;

  /// Ours, and the copy `share_plus` makes on Android.
  static const _folders = ['exports', 'share_plus'];

  @override
  Future<bool> export(Uint8List bytes, String name, String mimeType) async {
    final dir = Directory('${(await temporaryDirectory()).path}/exports');
    await dir.create(recursive: true);
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File('${dir.path}/$safe');
    try {
      await file.writeAsBytes(bytes, flush: true);
      final share = shareSheet ?? SharePlus.instance.share;
      final result = await share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType, name: safe)],
          subject: safe,
        ),
      );
      return result.status != ShareResultStatus.dismissed;
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<void> clear() async {
    final root = await temporaryDirectory();
    for (final name in _folders) {
      final dir = Directory('${root.path}/$name');
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  }
}
