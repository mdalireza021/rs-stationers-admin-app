import 'package:file_picker/file_picker.dart';

import '../../error/failures.dart';
import '../domain/file_services.dart';
import '../domain/picked_file.dart';

/// [FilePickerService] on top of the `file_picker` plugin.
class FilePickerServiceImpl implements FilePickerService {
  const FilePickerServiceImpl();

  @override
  Future<PickedFile?> pick(FileRule rule) async {
    try {
      final file = await FilePicker.pickFile(
        type: rule.image ? FileType.image : FileType.custom,
        allowedExtensions: rule.image ? null : rule.extensions,
        // iPhone photos are HEIC; ask iOS for a JPEG the server accepts.
        darwinOptions: const DarwinOptions(
          assetRepresentationMode: DarwinAssetRepresentationMode.compatible,
        ),
      );
      if (file == null) return null;
      final size = await file.length();
      final early = size == null ? null : rule.check(file.name, size);
      if (early != null) throw FileRejectedFailure(early);
      final bytes = await file.readAsBytes();
      final late = rule.check(file.name, bytes.length);
      if (late != null) throw FileRejectedFailure(late);
      return PickedFile(
        name: file.name,
        bytes: bytes,
        mimeType: rule.mimeFor(file.name),
      );
    } on Failure {
      rethrow;
    } catch (_) {
      // Permission refused, an unreadable cloud file, and the like.
      throw const FileRejectedFailure('Could not open that file.');
    } finally {
      // The picker may copy the file into the cache; never keep it.
      await FilePicker.clearTemporaryFiles().catchError((_) {});
    }
  }

  @override
  Future<PickedFiles> pickMany(FileRule rule) async {
    try {
      final picked = await FilePicker.pickFiles(
        type: rule.image ? FileType.image : FileType.custom,
        allowedExtensions: rule.image ? null : rule.extensions,
        darwinOptions: const DarwinOptions(
          assetRepresentationMode: DarwinAssetRepresentationMode.compatible,
        ),
      );
      final files = <PickedFile>[];
      final rejected = <String>[];
      for (final f in picked) {
        try {
          final size = await f.length();
          final early = size == null ? null : rule.check(f.name, size);
          if (early != null) {
            rejected.add('${f.name}: $early');
            continue;
          }
          final bytes = await f.readAsBytes();
          final late = rule.check(f.name, bytes.length);
          if (late != null) {
            rejected.add('${f.name}: $late');
            continue;
          }
          files.add(
            PickedFile(
              name: f.name,
              bytes: bytes,
              mimeType: rule.mimeFor(f.name),
            ),
          );
        } catch (_) {
          rejected.add('${f.name}: could not open it.');
        }
      }
      return PickedFiles(files, rejected: rejected);
    } catch (_) {
      throw const FileRejectedFailure('Could not open those files.');
    } finally {
      await FilePicker.clearTemporaryFiles().catchError((_) {});
    }
  }
}
