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
import '../../domain/entities/system_job.dart';
import '../../domain/entities/system_restore.dart';
import '../providers/system_providers.dart';
import 'system_widgets.dart';

/// The error text of a failure, with the server's reasons below it.
String failureText(Failure f) => [f.message, ...f.details].join('\n');

/// Asks for a note and starts a backup. The page that follows shows its
/// progress.
Future<void> startBackupFlow(BuildContext context, WidgetRef ref) async {
  final note = await showDialog<String>(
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Back up the database'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Makes a downloadable .dump of the development database. It can '
          'take a few minutes.',
        ),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _note,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Note (optional)',
            hintText: 'before the price update',
          ),
        ),
      ],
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
  final label = await showDialog<String>(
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New recovery point'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Saves the database as it is now, so it can be returned to in '
          'seconds. The Neon plan limits how many can exist.',
        ),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _label,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'Label (optional)',
            hintText: 'before-import',
            errorText: _error,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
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
  final DownloadTicket ticket;
  switch (ticketResult) {
    case Ok(:final value):
      ticket = value;
    case Err(:final failure):
      AppToast.error(context, failureText(failure));
      return;
  }
  final transfer = ref.read(bucketTransferProvider);
  final cancel = CancelToken();
  final progress = ValueNotifier<double?>(null);
  final navigator = Navigator.of(context, rootNavigator: true);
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
              Text(ticket.filename),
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
  File? file;
  String? error;
  var shared = false;
  try {
    final dir = Directory(
      '${(await getTemporaryDirectory()).path}/system_backups',
    );
    final safe = ticket.filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    file = File('${dir.path}/$safe');
    await transfer.download(
      ticket.request,
      file,
      expectedSha256: ticket.sha256,
      cancelToken: cancel,
      onProgress: (done, total) =>
          progress.value = total > 0 ? done / total : null,
    );
    navigator.pop();
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, name: safe)],
        subject: safe,
      ),
    );
    shared = result.status != ShareResultStatus.dismissed;
  } on Failure catch (f) {
    navigator.pop();
    if (f.message != 'Cancelled') error = failureText(f);
  } catch (_) {
    navigator.pop();
    error = 'The download could not be saved.';
  } finally {
    progress.dispose();
    try {
      if (file != null && await file.exists()) await file.delete();
    } catch (_) {}
  }
  if (!context.mounted) return;
  if (error != null) {
    AppToast.error(context, error);
  } else if (shared) {
    AppToast.success(context, 'Shared ${ticket.filename}');
  }
}

/// Opens the restore page for a source.
void openRestore(BuildContext context, String type, [String? id]) =>
    context.push('/system/restore?type=$type${id == null ? '' : '&id=$id'}');
