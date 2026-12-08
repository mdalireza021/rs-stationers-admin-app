import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/download_store_impl.dart';
import 'data/file_opener_impl.dart';
import 'data/file_picker_service_impl.dart';
import 'data/file_saver_impl.dart';
import 'domain/file_services.dart';

/// Overridden in tests with fakes.
final filePickerServiceProvider = Provider<FilePickerService>(
  (ref) => const FilePickerServiceImpl(),
);

final fileSaverProvider = Provider<FileSaver>((ref) => const FileSaverImpl());

final fileOpenerProvider = Provider<FileOpener>(
  (ref) => const FileOpenerImpl(),
);

final downloadStoreProvider = Provider<DownloadStore>(
  (ref) => const DownloadStoreImpl(),
);
