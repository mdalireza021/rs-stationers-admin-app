import 'package:material_ui/material_ui.dart';

import '../../files/domain/file_services.dart';
import '../feedback.dart';

/// Opens a downloaded file in the system viewer and explains when it can't.
Future<void> openKeptFile(
  BuildContext context,
  FileOpener opener,
  String path,
) async {
  OpenOutcome outcome;
  try {
    outcome = await opener.open(path);
  } catch (_) {
    outcome = OpenOutcome.failed;
  }
  if (!context.mounted) return;
  switch (outcome) {
    case OpenOutcome.opened:
      break;
    case OpenOutcome.missing:
      AppToast.info(
        context,
        'This file is no longer on the device. Download it again.',
      );
    case OpenOutcome.noApp:
      AppToast.error(context, 'No app on this device can open this file.');
    case OpenOutcome.failed:
      AppToast.error(context, 'Could not open the file.');
  }
}
