import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/push.dart';
import '../../domain/usecases/push_use_cases.dart';

BadgeTone pushStatusTone(String status) => switch (status) {
  'sent' => BadgeTone.success,
  'sending' => BadgeTone.info,
  'partial' => BadgeTone.warning,
  'failed' => BadgeTone.danger,
  _ => BadgeTone.neutral,
};

class PushStatusBadge extends StatelessWidget {
  const PushStatusBadge(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) =>
      StatusBadge(pushStatusLabel(status), tone: pushStatusTone(status));
}

/// A warning strip, for the notes a form shows before saving.
class PushNote extends StatelessWidget {
  const PushNote(
    this.message, {
    super.key,
    this.icon = Icons.info_outline_rounded,
    this.warning = false,
    this.action,
  });
  final String message;
  final IconData icon;
  final bool warning;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = context.appColors;
    final bg = warning ? c.warningContainer : s.surfaceContainerHigh;
    final fg = warning ? c.onWarningContainer : s.onSurfaceVariant;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md - 4,
          vertical: Gap.sm,
        ),
        child: Row(
          children: [
            Icon(icon, size: IconSizes.md, color: fg),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(message, style: TextStyle(color: fg)),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Warns about `{{...}}` in [texts] that is not one of [allowed]: the phone
/// would show it as written. Shows nothing when there is none.
class PlaceholderWarning extends StatelessWidget {
  const PlaceholderWarning({
    super.key,
    required this.texts,
    this.allowed = const [],
  });
  final List<String> texts;
  final List<String> allowed;

  @override
  Widget build(BuildContext context) {
    final unknown = {for (final t in texts) ...unknownPlaceholders(t, allowed)};
    if (unknown.isEmpty) return const SizedBox.shrink();
    final message = allowed.isEmpty
        ? 'Campaigns have no placeholders: ${unknown.join(', ')} is sent as written.'
        : '${unknown.join(', ')} is not a placeholder and is sent as written. '
              'Use ${allowed.map((a) => '{{$a}}').join(', ')}.';
    return PushNote(
      message,
      key: const ValueKey('placeholder-warning'),
      icon: Icons.warning_amber_rounded,
      warning: true,
    );
  }
}

/// Roughly how an Android phone shows the notification.
class PushPreview extends StatelessWidget {
  const PushPreview({
    super.key,
    required this.title,
    required this.body,
    this.imageUrl,
  });
  final String title;
  final String body;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final image = imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Preview', style: t.textTheme.labelLarge),
        const SizedBox(height: Gap.sm),
        Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(Gap.md - 4),
          decoration: BoxDecoration(
            color: s.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(Radii.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.storefront_rounded, size: 14, color: s.primary),
                  const SizedBox(width: 6),
                  Text(
                    'RS Stationers · now',
                    style: t.textTheme.labelSmall?.copyWith(
                      color: s.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title.trim().isEmpty ? 'Title' : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.titleSmall,
              ),
              Text(
                body.trim().isEmpty ? 'Message' : body,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.bodyMedium,
              ),
              if (image != null && image.isNotEmpty) ...[
                const SizedBox(height: Gap.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sm),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: s.surfaceContainerHigh,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: s.outline,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Phones cut long titles to one line. Push text shows on a locked screen.',
          style: t.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// The outcome of a send: status, counts and the reason it failed.
class PushResultCard extends StatelessWidget {
  const PushResultCard(this.push, {super.key, this.onContinue});
  final PushNotification push;

  /// Shown while the send is still `sending`.
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = push;
    final total = p.totalAudience;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Gap.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.title ?? 'Push #${p.pushNotificationId}',
                    style: t.textTheme.titleMedium,
                  ),
                ),
                PushStatusBadge(p.status),
              ],
            ),
            if (total > 0)
              LinearProgressIndicator(value: (p.processed / total).clamp(0, 1)),
            Wrap(
              spacing: Gap.lg,
              runSpacing: Gap.sm,
              children: [
                _Stat('Sent', '${p.sentCount}'),
                _Stat('Failed', '${p.failedCount}'),
                _Stat('Audience', '$total'),
                if (p.remaining > 0) _Stat('Left', '${p.remaining}'),
              ],
            ),
            if (p.error case final code?)
              PushNote(
                '$code: ${pushErrorLabel(code)}',
                icon: Icons.error_outline_rounded,
                warning: p.status == 'failed' || p.status == 'partial',
              ),
            if (p.isSending)
              PushNote(
                'Not finished: ${p.remaining} device(s) are left. Continue to send the rest.',
                warning: true,
                action: onContinue == null
                    ? null
                    : TextButton(
                        onPressed: onContinue,
                        child: const Text('Continue'),
                      ),
              ),
            Text(
              '${p.targetLabel} · ${formatDhakaDateTime(p.createdAt)}',
              style: t.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.textTheme.labelSmall),
        Text(value, style: t.textTheme.titleMedium),
      ],
    );
  }
}

/// Sends the rest of a `sending` push batch by batch behind a progress
/// dialog the admin can stop. Returns how it ended (null if [start] was not
/// sending).
Future<PushDriveResult?> showPushProgress(
  BuildContext context, {
  required PushNotification start,
  required Future<Result<PushNotification>> Function(int id) next,
}) async {
  if (!start.isSending) return null;
  return showDialog<PushDriveResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProgressDialog(start: start, next: next),
  );
}

class _ProgressDialog extends StatefulWidget {
  const _ProgressDialog({required this.start, required this.next});
  final PushNotification start;
  final Future<Result<PushNotification>> Function(int id) next;

  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  late PushNotification _push = widget.start;
  bool _stop = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final r = await drivePushSend(
      start: widget.start,
      next: widget.next,
      stopped: () => _stop || !mounted,
      onProgress: (p) {
        if (mounted) setState(() => _push = p);
      },
    );
    if (mounted) Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final total = _push.totalAudience;
    return AlertDialog(
      title: const Text('Sending'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: total == 0 ? null : (_push.processed / total).clamp(0, 1),
            ),
            const SizedBox(height: Gap.sm),
            Text('${_push.processed} of $total devices'),
            const SizedBox(height: 4),
            Text(
              'Stopping keeps the send open: continue it later from the history.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _stop ? null : () => setState(() => _stop = true),
          child: Text(_stop ? 'Stopping…' : 'Stop'),
        ),
      ],
    );
  }
}
