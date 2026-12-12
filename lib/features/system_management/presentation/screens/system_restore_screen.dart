import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../data/datasources/bucket_transfer.dart';
import '../../data/datasources/dump_picker.dart';
import '../../domain/entities/system_restore.dart';
import '../providers/system_providers.dart';
import '../widgets/system_widgets.dart';

/// The largest dump the server accepts.
const maxDumpBytes = 2 * 1024 * 1024 * 1024;

/// Restoring the development database, the most destructive action here.
///
/// Steps: choose the source (a file is uploaded first), read the server's
/// preview and checks, then type the confirmation phrase and the account
/// password. The restore itself runs as a job on the next page.
class SystemRestoreScreen extends ConsumerStatefulWidget {
  const SystemRestoreScreen({super.key, required this.type, this.id});

  /// `BACKUP`, `RECOVERY_POINT`, `TIMESTAMP` or `UPLOAD` (a file on the phone).
  final String type;
  final String? id;

  @override
  ConsumerState<SystemRestoreScreen> createState() =>
      _SystemRestoreScreenState();
}

class _SystemRestoreScreenState extends ConsumerState<SystemRestoreScreen> {
  RestoreSource? _source;
  RestorePreview? _preview;
  Failure? _failure;
  bool _working = false;
  String _workingLabel = '';
  double? _progress;

  DateTime? _timestamp;

  final _phrase = TextEditingController();
  final _password = TextEditingController();
  String? _passwordError;

  /// Reused when the same request is retried after a lost connection.
  String _key = newIdempotencyKey();

  @override
  void initState() {
    super.initState();
    switch (widget.type) {
      case 'BACKUP':
        final id = int.tryParse(widget.id ?? '');
        if (id != null) _check(RestoreFromBackup(id));
      case 'RECOVERY_POINT':
        final id = widget.id;
        if (id != null && id.isNotEmpty) _check(RestoreFromRecoveryPoint(id));
      case 'TIMESTAMP':
        _timestamp = DateTime.now().subtract(const Duration(hours: 1));
    }
  }

  @override
  void dispose() {
    _phrase.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Asks the server what restoring [source] would do. Changes nothing.
  Future<void> _check(RestoreSource source) async {
    setState(() {
      _working = true;
      _workingLabel = 'Checking the source…';
      _progress = null;
      _failure = null;
      _source = source;
      _preview = null;
    });
    final r = await ref.read(systemRepositoryProvider).validateRestore(source);
    if (!mounted) return;
    setState(() {
      _working = false;
      switch (r) {
        case Ok(:final value):
          _preview = value;
          _key = newIdempotencyKey();
        case Err(:final failure):
          _failure = failure;
      }
    });
  }

  Future<void> _pickAndUpload() async {
    setState(() => _failure = null);
    final PickedDump? picked;
    try {
      picked = await ref.read(dumpPickerProvider).pick();
    } on Failure catch (f) {
      setState(() => _failure = f);
      return;
    }
    if (picked == null || !mounted) return;
    final name = picked.name;
    if (!name.toLowerCase().endsWith('.dump') ||
        name.contains('/') ||
        name.contains(r'\')) {
      setState(
        () => _failure = const FileRejectedFailure(
          'Choose a .dump file made by a backup from this app.',
        ),
      );
      return;
    }
    setState(() {
      _working = true;
      _workingLabel = 'Reading the file…';
      _progress = null;
    });
    try {
      final digest = await BucketTransfer.digest(picked.open());
      if (digest.length < 1 || digest.length > maxDumpBytes) {
        throw const FileRejectedFailure(
          'The file must be between 1 byte and 2 GB.',
        );
      }
      final ticket =
          (await ref
                  .read(systemRepositoryProvider)
                  .uploadTicket(
                    UploadDraft(
                      filename: name,
                      sizeBytes: digest.length,
                      sha256: digest.sha256,
                    ),
                  ))
              .getOrThrow();
      if (!mounted) return;
      setState(() {
        _workingLabel = 'Uploading $name…';
        _progress = 0;
      });
      await ref
          .read(bucketTransferProvider)
          .upload(
            ticket.upload,
            bytes: picked.open(),
            length: digest.length,
            onProgress: (done, total) {
              if (mounted && total > 0) {
                setState(() => _progress = done / total);
              }
            },
          );
      if (!mounted) return;
      await _check(RestoreFromBackup(ticket.backupId));
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _failure = f;
      });
    }
  }

  Future<void> _pickTimestamp() async {
    final now = DateTime.now();
    final base = _timestamp ?? now.subtract(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: now.subtract(const Duration(days: 31)),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null || !mounted) return;
    setState(
      () => _timestamp = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  bool get _confirmed =>
      _preview != null &&
      _preview!.restorable &&
      _phrase.text.trim() == _preview!.confirmationPhrase &&
      _password.text.isNotEmpty;

  Future<void> _restore() async {
    final source = _source, preview = _preview;
    if (source == null || preview == null || !_confirmed || _working) return;
    setState(() {
      _working = true;
      _workingLabel = 'Starting the restore…';
      _progress = null;
      _failure = null;
      _passwordError = null;
    });
    final r = await ref
        .read(systemRepositoryProvider)
        .startRestore(
          source,
          confirmation: _phrase.text.trim(),
          password: _password.text,
          idempotencyKey: _key,
        );
    if (!mounted) return;
    switch (r) {
      case Ok(:final value):
        _password.clear();
        invalidateSystem(ref);
        context.pushReplacement('/system/jobs/${value.jobId}?source=restore');
      case Err(:final failure):
        setState(() {
          _working = false;
          // A lost connection may still have started the job: retry the same
          // action with the same key. Anything else is a new attempt.
          if (failure is! NetworkFailure) _key = newIdempotencyKey();
          if (failure.code == 'SYSTEM_REAUTH_FAILED') {
            _passwordError = 'That is not your password.';
            _password.clear();
          } else {
            _failure = failure;
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(title: const PageTitle('Restore', section: 'System')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: ListView(
            padding: const EdgeInsets.all(Gap.md),
            children: [
              if (_failure != null) FailureBanner(_failure!),
              if (_working) _Working(label: _workingLabel, progress: _progress),
              if (!_working && preview == null) _sourceStep(),
              if (preview != null) ...[
                _PreviewCard(preview: preview),
                const SizedBox(height: Gap.md),
                _confirmStep(preview),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceStep() {
    final t = Theme.of(context).textTheme;
    switch (widget.type) {
      case 'UPLOAD':
        return _Step(
          title: 'Restore from a file',
          body:
              'Choose a .dump file that was made by a backup from this system. '
              'Other files and SQL scripts are refused.',
          child: FilledButton.icon(
            onPressed: _pickAndUpload,
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('Choose a .dump file'),
          ),
        );
      case 'TIMESTAMP':
        final ts = _timestamp;
        return _Step(
          title: 'Restore to a point in time',
          body:
              'Returns the development branch to how it was at a moment inside '
              'the Neon history window (6 hours on the Free plan, longer on '
              'paid plans). Pick the time on this phone; it is shown below in '
              'Dhaka time.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ts == null ? 'No time chosen' : formatDhakaDateTime(ts.toUtc()),
                style: t.titleMedium,
              ),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickTimestamp,
                    icon: const Icon(Icons.event_outlined),
                    label: const Text('Choose time'),
                  ),
                  FilledButton(
                    onPressed: ts == null || ts.isAfter(DateTime.now())
                        ? null
                        : () => _check(RestoreToTimestamp(ts)),
                    child: const Text('Check'),
                  ),
                ],
              ),
            ],
          ),
        );
      default:
        return _Step(
          title: 'Restore',
          body: 'The source could not be checked.',
          child: _source == null
              ? const SizedBox.shrink()
              : OutlinedButton.icon(
                  onPressed: () => _check(_source!),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
        );
    }
  }

  Widget _confirmStep(RestorePreview preview) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    if (!preview.restorable) {
      return Card(
        margin: EdgeInsets.zero,
        color: s.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Text(
            'This source cannot be restored. Fix the failed checks above or '
            'choose another source.',
            style: TextStyle(color: s.onErrorContainer),
          ),
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirm', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            Text('Type ${preview.confirmationPhrase} to confirm.'),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _phrase,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(hintText: preview.confirmationPhrase),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.md),
            const Text('Enter your password again.'),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _password,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: _passwordError,
              ),
              onChanged: (_) => setState(() => _passwordError = null),
            ),
            const SizedBox(height: Gap.md),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: s.error,
                foregroundColor: s.onError,
              ),
              onPressed: _confirmed && !_working ? _restore : null,
              icon: const Icon(Icons.warning_amber_rounded),
              label: const Text('Restore the database'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.title, required this.body, required this.child});
  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.xs),
          Text(body),
          const SizedBox(height: Gap.md),
          child,
        ],
      ),
    ),
  );
}

class _Working extends StatelessWidget {
  const _Working({required this.label, required this.progress});
  final String label;
  final double? progress;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: Gap.sm),
          LinearProgressIndicator(value: progress),
        ],
      ),
    ),
  );
}

/// What the server says restoring would do: every consequence, every check.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.preview});
  final RestorePreview preview;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What will happen', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            InfoRow('Source', preview.source),
            InfoRow('Replaces', preview.targetBranchId),
            InfoRow(
              'Data returns to',
              formatDhakaDateTime(preview.recoveryTimestamp),
            ),
            const SizedBox(height: Gap.sm),
            for (final c in preview.consequences)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 18, color: s.error),
                    const SizedBox(width: Gap.sm),
                    Expanded(child: Text(c)),
                  ],
                ),
              ),
            if (preview.checks.isNotEmpty) ...[
              const SizedBox(height: Gap.md),
              Text('Checks', style: t.titleSmall),
              for (final c in preview.checks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        switch (c.result) {
                          CheckResult.passed => Icons.check_circle_rounded,
                          CheckResult.failed => Icons.cancel_rounded,
                          CheckResult.deferred => Icons.schedule_rounded,
                        },
                        size: 18,
                        color: switch (c.result) {
                          CheckResult.passed => s.primary,
                          CheckResult.failed => s.error,
                          CheckResult.deferred => s.outline,
                        },
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(child: Text('${c.name}: ${c.detail}')),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
