import 'package:material_ui/material_ui.dart';

import '../error/failures.dart';
import 'theme.dart';
import 'tokens.dart';
import 'typography.dart';

export 'feedback.dart';
export 'shimmer.dart';

/// Error with a Retry button. A 403 shows [NoAccessState] instead.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is Failure ? error as Failure : null;
    if (failure is ForbiddenFailure) {
      return NoAccessState(
        // A bare "Forbidden" from the server tells the user nothing.
        message: failure.message == 'Forbidden' ? null : failure.message,
      );
    }
    final (icon, title) = switch (failure) {
      NetworkFailure() => (Icons.wifi_off_rounded, 'You are offline'),
      NotFoundFailure() => (Icons.search_off_rounded, 'Not found'),
      RateLimitFailure() => (Icons.hourglass_top_rounded, 'Slow down'),
      _ => (Icons.error_outline_rounded, 'Something went wrong'),
    };
    final message = failure?.message ?? error.toString();
    return StateView(
      icon: icon,
      tone: StateTone.error,
      title: title,
      message: message,
      details: failure?.details ?? const [],
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
    );
  }
}

/// Shown when the account lacks the permission a screen needs.
class NoAccessState extends StatelessWidget {
  const NoAccessState({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) => StateView(
    icon: Icons.lock_outline_rounded,
    tone: StateTone.error,
    title: 'No access',
    message: message ?? 'Your account has no access to this.',
    details: const ['Ask an administrator to grant the permission.'],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.message = 'Nothing here yet',
    this.icon = Icons.inbox_outlined,
    this.title,
    this.action,
  });
  final String message;
  final IconData icon;
  final String? title;
  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      StateView(icon: icon, title: title, message: message, action: action);
}

enum StateTone { neutral, error }

/// The layout shared by the empty, error and no-access states: a tinted icon,
/// a title, a message, optional details and an action.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.message,
    this.title,
    this.details = const [],
    this.action,
    this.tone = StateTone.neutral,
  });
  final IconData icon;
  final String? title;
  final String message;
  final List<String> details;
  final Widget? action;
  final StateTone tone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final (bg, fg) = tone == StateTone.error
        ? (s.errorContainer, s.onErrorContainer)
        : (s.surfaceContainerHigh, s.onSurfaceVariant);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(Radii.lg),
                ),
                child: Icon(icon, size: 30, color: fg),
              ),
              const SizedBox(height: Gap.md),
              if (title != null) ...[
                Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: t.textTheme.titleMedium,
                ),
                const SizedBox(height: Gap.xs),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: t.textTheme.bodyMedium?.copyWith(
                  color: s.onSurfaceVariant,
                ),
              ),
              for (final d in details)
                Padding(
                  padding: const EdgeInsets.only(top: Gap.xs),
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: t.textTheme.bodySmall,
                  ),
                ),
              if (action != null) ...[const SizedBox(height: Gap.md), action!],
            ],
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
    final c = context.appColors;
    final (bg, fg) = switch (tone) {
      BadgeTone.success => (c.successContainer, c.onSuccessContainer),
      BadgeTone.warning => (c.warningContainer, c.onWarningContainer),
      BadgeTone.danger => (s.errorContainer, s.onErrorContainer),
      BadgeTone.info => (s.primaryContainer, s.onPrimaryContainer),
      BadgeTone.neutral => (s.surfaceContainerHighest, s.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

enum BadgeTone { success, warning, danger, info, neutral }

BadgeTone orderStatusTone(String s) => switch (s) {
  'Complete' || 'Paid' || 'Delivered' => BadgeTone.success,
  'Confirmed' || 'Processing' || 'Shipped' => BadgeTone.info,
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
            Text(value, style: t.textTheme.headlineSmall?.tabular),
            if (caption != null) Text(caption!, style: t.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// A save failure listed above a form: the message and each server reason.
class FailureBanner extends StatelessWidget {
  const FailureBanner(this.failure, {super.key});
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: Gap.md),
        padding: const EdgeInsets.all(Gap.md),
        decoration: BoxDecoration(
          color: s.errorContainer,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: s.error.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: IconSizes.md,
              color: s.onErrorContainer,
            ),
            const SizedBox(width: Gap.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    failure.message,
                    style: text.titleSmall?.copyWith(color: s.onErrorContainer),
                  ),
                  for (final d in failure.details)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• $d',
                        style: text.bodyMedium?.copyWith(
                          color: s.onErrorContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
