import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/file_picker_service_impl.dart';
import 'data/file_saver_impl.dart';
import 'domain/file_services.dart';

/// Overridden in tests with fakes.
final filePickerServiceProvider = Provider<FilePickerService>(
  (ref) => const FilePickerServiceImpl(),
);

final fileSaverProvider = Provider<FileSaver>((ref) => const FileSaverImpl());
