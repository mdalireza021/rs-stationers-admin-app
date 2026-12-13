import 'dart:typed_data';

import 'picked_file.dart';

/// Lets the user choose a file. The platform picker lives in the data layer.
abstract interface class FilePickerService {
  /// The chosen file, or null if the user cancelled.
  ///
  /// Throws `FileRejectedFailure` when the file breaks [rule]. Any temporary
  /// copy the platform made is deleted before this returns.
  Future<PickedFile?> pick(FileRule rule);

  /// Several files at once; empty if the user cancelled. Files that break
  /// [rule] are not returned but listed in [PickedFiles.rejected].
  Future<PickedFiles> pickMany(FileRule rule);
}

/// The outcome of [FilePickerService.pickMany].
class PickedFiles {
  const PickedFiles(this.files, {this.rejected = const []});
  final List<PickedFile> files;

  /// "name: reason" for each file left out.
  final List<String> rejected;

  static const none = PickedFiles([]);
}

/// Hands a downloaded file to the user without keeping it on the device
/// (exports carry customer details).
abstract interface class FileSaver {
  /// Opens the share sheet for [bytes] (save to Files, mail, Drive...) and
  /// deletes the temporary copy afterwards. False if the user dismissed it.
  Future<bool> export(Uint8List bytes, String name, String mimeType);

  /// Deletes any temporary copy left behind.
  Future<void> clear();
}

/// What happened when a kept file was handed to the system viewer.
enum OpenOutcome { opened, missing, noApp, failed }

/// Opens a file on the device with the app the user picked for its type.
abstract interface class FileOpener {
  Future<OpenOutcome> open(String path);
}

/// Keeps downloaded files in the app's private storage so a notification can
/// open them later. They hold customer details, so they are deleted on
/// sign-out and after a day.
abstract interface class DownloadStore {
  /// Writes [bytes] as [name] (made safe for the file system) and returns the
  /// absolute path. An existing file of that name is replaced.
  Future<String> save(Uint8List bytes, String name);

  /// Deletes files older than [maxAge].
  Future<void> prune({Duration maxAge = const Duration(days: 1)});

  /// Deletes every kept file.
  Future<void> clear();
}
