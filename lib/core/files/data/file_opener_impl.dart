import 'dart:io';

import 'package:open_filex/open_filex.dart';

import '../domain/file_services.dart';

/// [FileOpener] on `open_filex`.
class FileOpenerImpl implements FileOpener {
  const FileOpenerImpl();

  @override
  Future<OpenOutcome> open(String path) async {
    if (!await File(path).exists()) return OpenOutcome.missing;
    final result = await OpenFilex.open(path);
    return switch (result.type) {
      ResultType.done => OpenOutcome.opened,
      ResultType.fileNotFound => OpenOutcome.missing,
      ResultType.noAppToOpen => OpenOutcome.noApp,
      _ => OpenOutcome.failed,
    };
  }
}
