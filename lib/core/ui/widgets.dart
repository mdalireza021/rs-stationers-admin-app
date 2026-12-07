import 'package:flutter/material.dart';

import '../error/failures.dart';
import 'tokens.dart';

/// Error with a Retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is Failure ? error as Failure : null;
    final icon = switch (failure) {
      NetworkFailure() => Icons.wifi_off_rounded,
      ForbiddenFailure() => Icons.lock_outline_rounded,
      _ => Icons.error_outline_rounded,
    };
    // A bare "Forbidden" from the server tells the user nothing.
    final message =
        failure is ForbiddenFailure && failure.message == 'Forbidden'
        ? 'Your account has no access to this.'
        : failure?.message ?? error.toString();
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: scheme.error),
              const SizedBox(height: Gap.md),
              Text(message, textAlign: TextAlign.center),
              for (final d in failure?.details ?? const <String>[])
                Padding(
                  padding: const EdgeInsets.only(top: Gap.xs),
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (onRetry != null) ...[
                const SizedBox(height: Gap.md),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.message = 'Nothing here yet',
    this.icon = Icons.inbox_outlined,
  });
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: scheme.outline),
          const SizedBox(height: Gap.sm),
          Text(message, style: TextStyle(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Pulsing placeholder rows shown while a list loads.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 8});
  final int count;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Opacity(
          opacity: 0.45 + 0.4 * _c.value,
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Gap.md),
            itemCount: widget.count,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
            itemBuilder: (_, _) => Container(
              height: 64,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(Radii.md),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small colored pill for order, payment and shipping states.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.neutral});
  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (bg, fg) = switch (tone) {
      BadgeTone.success => (const Color(0xFFD9F2E1), const Color(0xFF0B5D2A)),
      BadgeTone.warning => (const Color(0xFFFFEFC7), const Color(0xFF7A5200)),
      BadgeTone.danger => (s.errorContainer, s.onErrorContainer),
      BadgeTone.info => (s.primaryContainer, s.onPrimaryContainer),
      BadgeTone.neutral => (s.surfaceContainerHighest, s.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

enum BadgeTone { success, warning, danger, info, neutral }

BadgeTone orderStatusTone(String s) => switch (s) {
  'Complete' || 'Paid' || 'Delivered' => BadgeTone.success,
  'Processing' || 'Shipped' => BadgeTone.info,
  'Pending' || 'NotYetShipped' => BadgeTone.warning,
  'Cancelled' || 'Voided' => BadgeTone.danger,
  _ => BadgeTone.neutral,
};

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.caption,
  });
  final String label;
  final String value;
  final String? caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: t.colorScheme.primary),
                  const SizedBox(width: Gap.sm),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: t.textTheme.labelLarge?.copyWith(
                      color: t.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm),
            Text(
              value,
              style: t.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (caption != null) Text(caption!, style: t.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Confirm',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// A save failure listed above a form: the message and each server reason.
class FailureBanner extends StatelessWidget {
  const FailureBanner(this.failure, {super.key});
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.md),
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: s.errorContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure.message,
            style: TextStyle(
              color: s.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final d in failure.details)
            Text('• $d', style: TextStyle(color: s.onErrorContainer)),
        ],
      ),
    );
  }
}
