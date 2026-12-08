import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/file_services.dart';

/// [DownloadStore] in `<app support>/downloads`. The temporary folder is not
/// used because the system may empty it before the notification is tapped.
class DownloadStoreImpl implements DownloadStore {
  const DownloadStoreImpl({
    this.baseDirectory = getApplicationSupportDirectory,
    this.now = DateTime.now,
  });

  final Future<Directory> Function() baseDirectory;
  final DateTime Function() now;

  Future<Directory> _dir() async =>
      Directory('${(await baseDirectory()).path}/downloads');

  @override
  Future<String> save(Uint8List bytes, String name) async {
    final dir = await _dir();
    await dir.create(recursive: true);
    var safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    if (safe.isEmpty || safe == '.' || safe == '..') safe = 'download';
    final file = File('${dir.path}/$safe');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<void> prune({Duration maxAge = const Duration(days: 1)}) async {
    final dir = await _dir();
    if (!await dir.exists()) return;
    final cutoff = now().subtract(maxAge);
    await for (final entry in dir.list()) {
      if (entry is! File) continue;
      if ((await entry.lastModified()).isBefore(cutoff)) await entry.delete();
    }
  }

  @override
  Future<void> clear() async {
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
