import 'package:file_picker/file_picker.dart';

import '../../../../core/error/failures.dart';

/// A `.dump` the user chose. It is read as a stream, never into memory.
class PickedDump {
  const PickedDump({required this.name, required this.open});
  final String name;

  /// A fresh stream of the file's bytes on every call (it is read twice:
  /// once for its checksum, once to upload).
  final Stream<List<int>> Function() open;
}

/// Lets the user choose a backup file on the device. Replaced in tests.
abstract interface class DumpPicker {
  /// The chosen file, or null if the user cancelled.
  Future<PickedDump?> pick();
}

class FileDumpPicker implements DumpPicker {
  const FileDumpPicker();

  @override
  Future<PickedDump?> pick() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return null;
      return PickedDump(name: file.name, open: file.readAsByteStream);
    } catch (_) {
      throw const FileRejectedFailure('Could not open that file.');
    }
  }
}
