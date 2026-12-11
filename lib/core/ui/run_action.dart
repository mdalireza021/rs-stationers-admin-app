import 'package:material_ui/material_ui.dart';

import '../result.dart';
import 'feedback.dart';

/// Awaits a one-off action (delete, status change) and reports it in a toast.
/// True when it succeeded. Errors listed by the server are shown with it.
Future<bool> runAction<T>(
  BuildContext context,
  Future<Result<T>> action, {
  required String success,
}) async {
  final r = await action;
  if (!context.mounted) return r is Ok<T>;
  switch (r) {
    case Ok():
      AppToast.success(context, success);
      return true;
    case Err(:final failure):
      AppToast.error(context, [failure.message, ...failure.details].join('\n'));
      return false;
  }
}
