import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:share_plus/share_plus.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/feedback.dart';
import '../../../../core/ui/tokens.dart';
import '../../data/datasources/bucket_transfer.dart';
import '../../domain/entities/system_job.dart';
import '../../domain/entities/system_restore.dart';
import '../providers/system_providers.dart';
import 'system_widgets.dart';
import '../../../../core/ui/forms/forms.dart';

/// The error text of a failure, with the server's reasons below it.
String failureText(Failure f) => [f.message, ...f.details].join('\n');

/// Asks for a note and starts a backup. The page that follows shows its
/// progress.
Future<void> startBackupFlow(BuildContext context, WidgetRef ref) async {
  final note = await showAppDialog<String>(
    context: context,
    builder: (_) => const _NoteDialog(),
  );
  if (note == null || !context.mounted) return;
  final r = await ref
      .read(systemRepositoryProvider)
      .startBackup(note: note, idempotencyKey: newIdempotencyKey());
  if (!context.mounted) return;
  switch (r) {
    case Ok(:final value):
      invalidateSystem(ref);
      final id = value.backupId;
      if (id != null) {
        openJob(context, id, JobSource.backup);
      } else {
        openJob(context, value.jobId, JobSource.job);
      }
    case Err(:final failure):
      AppToast.error(context, failureText(failure));
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    icon: Icons.backup_outlined,
    title: 'Back up the database',
    subtitle:
        'Makes a downloadable .dump of the development database. It can '
        'take a few minutes.',
    content: AppTextField(
      controller: _note,
      label: 'Note',
      labelTrailing: const Text('Optional'),
      hint: 'before the price update',
      maxLength: 120,
      textInputAction: TextInputAction.done,
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _note.text),
        child: const Text('Back up now'),
      ),
    ],
  );
}

/// Asks for an optional label and makes a recovery point.
Future<void> createRecoveryPointFlow(
  BuildContext context,
  WidgetRef ref,
) async {
  final label = await showAppDialog<String>(
    context: context,
    builder: (_) => const _LabelDialog(),
  );
  if (label == null || !context.mounted) return;
  final r = await ref
      .read(systemRepositoryProvider)
      .createRecoveryPoint(label: label, idempotencyKey: newIdempotencyKey());
  if (!context.mounted) return;
  switch (r) {
    case Ok(:final value):
      invalidateSystem(ref);
      if (value.status == JobStatus.completed) {
        AppToast.success(context, 'Recovery point created');
      } else {
        openJob(context, value.jobId, JobSource.job);
      }
    case Err(:final failure):
      AppToast.error(context, failureText(failure));
  }
}

final _labelPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

class _LabelDialog extends StatefulWidget {
  const _LabelDialog();
  @override
  State<_LabelDialog> createState() => _LabelDialogState();
}

class _LabelDialogState extends State<_LabelDialog> {
  final _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  String? get _error {
    final v = _label.text;
    if (v.isEmpty) return null;
    if (v.length > 32) return 'At most 32 characters';
    if (!_labelPattern.hasMatch(v)) {
      return 'Lower case letters, digits and single hyphens';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    icon: Icons.restore_rounded,
    title: 'New recovery point',
    subtitle:
        'Saves the database as it is now, so it can be returned to in '
        'seconds. The Neon plan limits how many can exist.',
    content: AppTextField(
      controller: _label,
      label: 'Label',
      labelTrailing: const Text('Optional'),
      hint: 'before-import',
      autocorrect: false,
      textInputAction: TextInputAction.done,
      serverError: _error,
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _error == null
            ? () => Navigator.pop(context, _label.text)
            : null,
        child: const Text('Create'),
      ),
    ],
  );
}

/// Deletes a backup file after the user types its id.
Future<void> deleteBackupFlow(
  BuildContext context,
  WidgetRef ref,
  int backupId,
) async {
  final ok = await confirmDialog(
    context,
    title: 'Delete backup $backupId?',
    message:
        'The file is removed from storage and cannot be recovered. The '
        'history entry stays.',
    confirm: 'Delete',
    destructive: true,
    requireText: '$backupId',
    icon: Icons.delete_outline_rounded,
  );
  if (!ok || !context.mounted) return;
  final r = await ref
      .read(systemRepositoryProvider)
      .deleteBackup(backupId, confirm: backupId);
  if (!context.mounted) return;
  switch (r) {
    case Ok():
      invalidateSystem(ref);
      AppToast.success(context, 'Backup deleted');
    case Err(:final failure):
      AppToast.error(context, failureText(failure));
  }
}

/// Deletes a recovery point after the user types its id.
Future<void> deleteRecoveryPointFlow(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final ok = await confirmDialog(
    context,
    title: 'Delete this recovery point?',
    message: 'The saved copy is deleted. Only super administrators can do it.',
    confirm: 'Delete',
    destructive: true,
    requireText: id,
    icon: Icons.delete_outline_rounded,
  );
  if (!ok || !context.mounted) return;
  final r = await ref
      .read(systemRepositoryProvider)
      .deleteRecoveryPoint(
        id,
        confirm: id,
        idempotencyKey: newIdempotencyKey(),
      );
  if (!context.mounted) return;
  switch (r) {
    case Ok():
      invalidateSystem(ref);
      AppToast.success(context, 'Recovery point deleted');
    case Err(:final failure):
      AppToast.error(context, failureText(failure));
  }
}

/// Downloads a backup into a temporary file, checks its checksum, offers it
/// through the share sheet and removes the temporary copy.
Future<void> downloadBackupFlow(
  BuildContext context,
  WidgetRef ref,
  int backupId,
) async {
  final ticketResult = await ref
      .read(systemRepositoryProvider)
      .downloadTicket(backupId);
  if (!context.mounted) return;
  if (ticketResult is Err<DownloadTicket>) {
    AppToast.error(context, failureText(ticketResult.failure));
    return;
  }
  final ticket = (ticketResult as Ok<DownloadTicket>).value;
  final transfer = ref.read(bucketTransferProvider);
  final cancel = CancelToken();
  final progress = ValueNotifier<double?>(null);
  final navigator = Navigator.of(context, rootNavigator: true);
  _showDownloadDialog(context, ticket.filename, progress, cancel);
  final outcome = await _downloadAndShare(
    transfer: transfer,
    ticket: ticket,
    cancel: cancel,
    progress: progress,
    closeDialog: navigator.pop,
  );
  progress.dispose();
  if (!context.mounted) return;
  if (outcome.error != null) {
    AppToast.error(context, outcome.error!);
  } else if (outcome.shared) {
    AppToast.success(context, 'Shared ${ticket.filename}');
  }
}

void _showDownloadDialog(
  BuildContext context,
  String filename,
  ValueNotifier<double?> progress,
  CancelToken cancel,
) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Downloading'),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, p, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(filename),
              const SizedBox(height: Gap.md),
              LinearProgressIndicator(value: p),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => cancel.cancel(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
}

/// What a download-and-share attempt ended in.
class _ShareOutcome {
  const _ShareOutcome({this.error, this.shared = false});
  final String? error;
  final bool shared;
}

// Kept apart from the dialog code: one function mixing awaits in try, catch
// and finally crashed the Dart AOT compiler.
Future<_ShareOutcome> _downloadAndShare({
  required BucketTransfer transfer,
  required DownloadTicket ticket,
  required CancelToken cancel,
  required ValueNotifier<double?> progress,
  required void Function() closeDialog,
}) async {
  final safe = ticket.filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  File? file;
  try {
    final tmp = await getTemporaryDirectory();
    final target = File('${tmp.path}/system_backups/$safe');
    file = target;
    await transfer.download(
      ticket.request,
      target,
      expectedSha256: ticket.sha256,
      cancelToken: cancel,
      onProgress: (done, total) =>
          progress.value = total > 0 ? done / total : null,
    );
    closeDialog();
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(target.path, name: safe)],
        subject: safe,
      ),
    );
    return _ShareOutcome(shared: result.status != ShareResultStatus.dismissed);
  } on Failure catch (f) {
    closeDialog();
    return _ShareOutcome(
      error: f.message == 'Cancelled' ? null : failureText(f),
    );
  } catch (_) {
    closeDialog();
    return const _ShareOutcome(error: 'The download could not be saved.');
  } finally {
    unawaited(_deleteQuietly(file));
  }
}

Future<void> _deleteQuietly(File? file) async {
  if (file == null) return;
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {}
}

/// Opens the restore page for a source.
void openRestore(BuildContext context, String type, [String? id]) =>
    context.push('/system/restore?type=$type${id == null ? '' : '&id=$id'}');
