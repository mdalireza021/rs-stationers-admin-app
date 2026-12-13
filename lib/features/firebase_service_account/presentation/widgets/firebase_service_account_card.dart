import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/files_providers.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/firebase_service_account_status.dart';
import '../../domain/usecases/firebase_service_account_use_cases.dart';
import '../providers/firebase_service_account_providers.dart';

/// Opens the Firebase credentials card in a sheet.
Future<void> showFirebaseServiceAccountSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.lg),
        child: FirebaseServiceAccountCard(),
      ),
    );

/// Status of the push-notification credentials, with upload and replace.
///
/// The picked key file is held in memory only for the upload, then dropped.
class FirebaseServiceAccountCard extends ConsumerStatefulWidget {
  const FirebaseServiceAccountCard({super.key});

  @override
  ConsumerState<FirebaseServiceAccountCard> createState() =>
      _FirebaseServiceAccountCardState();
}

class _FirebaseServiceAccountCardState
    extends ConsumerState<FirebaseServiceAccountCard> {
  bool _busy = false;
  double? _progress;
  Failure? _failure;
  bool _saved = false;

  Future<void> _upload(FirebaseServiceAccountStatus status) async {
    setState(() {
      _failure = null;
      _saved = false;
    });
    if (status.configured &&
        !await confirmDialog(
          context,
          title: 'Replace the Firebase key?',
          message:
              'Push notifications will use the new key at once. The current '
              'key for ${status.projectId ?? 'this project'} cannot be restored.',
          confirm: 'Replace',
          destructive: true,
          requireText: 'REPLACE',
          icon: Icons.key_rounded,
        )) {
      return;
    }
    PickedFile? file;
    try {
      file = await ref
          .read(filePickerServiceProvider)
          .pick(FileRule.serviceAccountJson);
    } on Failure catch (f) {
      setState(() => _failure = f);
      return;
    }
    if (file == null || !mounted) return;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    final r = await ref.read(uploadFirebaseServiceAccountUseCaseProvider)(
      UploadFirebaseServiceAccountParams(
        file,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      ),
    );
    file = null; // drop the key from memory as soon as it is sent
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        ref.invalidate(firebaseServiceAccountProvider);
        // Said here: a snackbar would sit behind this sheet.
        setState(() => _saved = true);
      case Err(:final failure):
        setState(() => _failure = _explain(failure));
    }
  }

  /// Words the API's upload errors for the person at the screen.
  static Failure _explain(Failure f) => switch (f) {
    PayloadTooLargeFailure() => const PayloadTooLargeFailure(
      'The file is larger than 32 KB.',
      ['Use the JSON key file exactly as Firebase downloaded it.'],
    ),
    ServiceUnavailableFailure() => const ServiceUnavailableFailure(
      'The server cannot store credentials.',
      ['Its encryption key is not set up. Ask the API team.'],
    ),
    _ => f,
  };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(firebaseServiceAccountProvider);
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.key_rounded, color: t.colorScheme.primary),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    'Firebase service account',
                    style: t.textTheme.titleMedium,
                  ),
                ),
                if (async.valueOrNull case final s?) _StateBadge(s),
              ],
            ),
            const SizedBox(height: Gap.xs),
            Text(
              'The key the server uses to send push notifications to the apps.',
              style: t.textTheme.bodySmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Gap.md),
            if (_failure != null) FailureBanner(_failure!),
            if (_saved)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: context.appColors.success,
                      ),
                      const SizedBox(width: Gap.sm),
                      const Expanded(
                        child: Text('Firebase service account saved'),
                      ),
                    ],
                  ),
                ),
              ),
            async.when(
              loading: () =>
                  const SizedBox(height: 160, child: DetailSkeleton(rows: 3)),
              error: (e, _) => SizedBox(
                height: 260,
                child: ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(firebaseServiceAccountProvider),
                ),
              ),
              data: (s) => _Body(
                status: s,
                busy: _busy,
                progress: _progress,
                onUpload: () => _upload(s),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge(this.s);
  final FirebaseServiceAccountStatus s;

  @override
  Widget build(BuildContext context) => !s.encryptionAvailable
      ? const StatusBadge('Unavailable', tone: BadgeTone.danger)
      : s.configured
      ? const StatusBadge('Configured', tone: BadgeTone.success)
      : const StatusBadge('Not configured', tone: BadgeTone.warning);
}

class _Body extends StatelessWidget {
  const _Body({
    required this.status,
    required this.busy,
    required this.progress,
    required this.onUpload,
  });
  final FirebaseServiceAccountStatus status;
  final bool busy;
  final double? progress;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = status;
    Widget row(String label, String? value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: t.textTheme.bodySmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value ?? '—')),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!s.encryptionAvailable)
          Container(
            padding: const EdgeInsets.all(Gap.sm + 4),
            decoration: BoxDecoration(
              color: context.appColors.warningContainer,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Text(
              'The server is not set up to store credentials.',
              style: TextStyle(color: context.appColors.onWarningContainer),
            ),
          )
        else if (s.configured) ...[
          row('Project ID', s.projectId),
          row('Client email', s.clientEmail),
          row('Key ID', s.privateKeyId),
          row(
            'Uploaded',
            s.uploadedAt == null
                ? null
                : '${formatDhakaDateTime(s.uploadedAt)}'
                      '${s.uploadedByCustomerId == null ? '' : ' by admin #${s.uploadedByCustomerId}'}',
          ),
        ] else
          Text(
            'Not configured. Upload the JSON key from Firebase Console → '
            'Project settings → Service accounts → Generate new private key.',
            style: t.textTheme.bodyMedium,
          ),
        const SizedBox(height: Gap.md),
        if (busy) ...[
          LinearProgressIndicator(
            value: progress,
            borderRadius: BorderRadius.circular(Radii.pill),
          ),
          const SizedBox(height: Gap.sm),
          Text('Uploading key…', style: t.textTheme.bodySmall),
        ] else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: s.encryptionAvailable ? onUpload : null,
              icon: Icon(
                s.configured ? Icons.swap_horiz_rounded : Icons.upload_rounded,
              ),
              label: Text(s.configured ? 'Replace key' : 'Upload key'),
            ),
          ),
        const SizedBox(height: Gap.sm),
        Text(
          'JSON, up to 32 KB. The key is never shown or kept on this device.',
          style: t.textTheme.bodySmall?.copyWith(
            color: t.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
