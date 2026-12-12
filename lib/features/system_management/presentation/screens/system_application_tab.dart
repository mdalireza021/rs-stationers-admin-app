import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/system_application.dart';
import '../providers/system_providers.dart';
import '../widgets/system_actions.dart';
import '../widgets/system_widgets.dart';

/// Redeploy of the development application, its deployments and its health.
class SystemApplicationTab extends ConsumerStatefulWidget {
  const SystemApplicationTab({super.key});

  @override
  ConsumerState<SystemApplicationTab> createState() =>
      _SystemApplicationTabState();
}

class _SystemApplicationTabState extends ConsumerState<SystemApplicationTab> {
  Timer? _timer;
  bool _busy = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// While a deployment is under way, ask again every few seconds.
  void _follow(AppStatus s) {
    final open =
        s.latestDeployment != null && !s.latestDeployment!.state.isFinal;
    if (!open) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      ref.invalidate(appStatusProvider);
    });
  }

  Future<void> _redeploy(AppStatus s) async {
    final ok = await confirmDialog(
      context,
      title: 'Redeploy the application?',
      message:
          'Builds the "${s.branch}" branch again on Vercel. The API may be '
          'briefly unavailable. Only super administrators can do this.',
      confirm: 'Redeploy',
      destructive: true,
      requireText: s.confirmationPhrase,
      icon: Icons.rocket_launch_outlined,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final r = await ref
        .read(systemRepositoryProvider)
        .redeploy(
          confirmation: s.confirmationPhrase,
          idempotencyKey: newIdempotencyKey(),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        AppToast.success(
          context,
          'Deployment triggered. It is not finished until it shows Ready.',
        );
        ref.invalidate(appStatusProvider);
        ref.invalidate(deploymentsControllerProvider);
        ref.invalidate(jobsControllerProvider);
      case Err(:final failure):
        AppToast.error(context, failureText(failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(appStatusProvider);
    final canRedeploy =
        ref.watch(systemOverviewProvider).valueOrNull?.canRedeploy ?? false;
    ref.listen(appStatusProvider, (_, next) {
      final s = next.valueOrNull;
      if (s != null) _follow(s);
    });
    return status.when(
      loading: () => const DetailSkeleton(),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(appStatusProvider),
      ),
      data: (s) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(deploymentsControllerProvider);
          ref.invalidate(appHealthProvider);
          ref.invalidate(appStatusProvider);
          await ref.read(appStatusProvider.future);
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Gap.md),
              children: [
                _StatusCard(
                  status: s,
                  canRedeploy: canRedeploy && s.redeployConfigured,
                  busy: _busy,
                  onRedeploy: () => _redeploy(s),
                ),
                const SizedBox(height: Gap.md),
                const _HealthCard(),
                const SizedBox(height: Gap.md),
                const _Deployments(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.status,
    required this.canRedeploy,
    required this.busy,
    required this.onRedeploy,
  });
  final AppStatus status;
  final bool canRedeploy;
  final bool busy;
  final VoidCallback onRedeploy;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = status.latestDeployment;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Application', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            InfoRow('Branch', status.branch),
            InfoRow('Deployed by', status.manager),
            InfoRow(
              'Cooldown',
              '${status.cooldownSeconds} s between redeploys',
            ),
            const SizedBox(height: Gap.sm),
            Text('Latest deployment', style: t.titleSmall),
            const SizedBox(height: Gap.xs),
            if (d == null)
              const Text('None triggered from here yet.')
            else
              _DeploymentSummary(d),
            const SizedBox(height: Gap.md),
            Align(
              alignment: Alignment.centerLeft,
              child: canRedeploy
                  ? _RedeployButton(busy: busy, onPressed: onRedeploy)
                  : Text(
                      'Redeploy is not set up on this server.',
                      style: t.bodySmall,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Redeploy button: busy while the request runs.
class _RedeployButton extends StatelessWidget {
  const _RedeployButton({required this.busy, required this.onPressed});
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: busy ? null : onPressed,
    icon: busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.rocket_launch_outlined),
    label: const Text('Redeploy'),
  );
}

class _DeploymentSummary extends StatelessWidget {
  const _DeploymentSummary(this.d);
  final Deployment d;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Gap.sm,
          children: [
            StatusBadge(d.state.label, tone: d.state.tone),
            if (d.healthStatus != null)
              StatusBadge(
                d.healthStatus!,
                tone: d.healthStatus == 'healthy'
                    ? BadgeTone.success
                    : BadgeTone.danger,
              ),
          ],
        ),
        const SizedBox(height: Gap.xs),
        InfoRow('Triggered', formatDhakaDateTime(d.triggeredAt)),
        if (d.url != null) InfoRow('URL', d.url!, selectable: true),
        if (d.hitProduction)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(
              'This deployment targets production. The deploy hook is '
              'misconfigured: tell the administrator.',
              style: TextStyle(color: s.error),
            ),
          ),
      ],
    );
  }
}

class _HealthCard extends ConsumerStatefulWidget {
  const _HealthCard();
  @override
  ConsumerState<_HealthCard> createState() => _HealthCardState();
}

class _HealthCardState extends ConsumerState<_HealthCard> {
  /// The health call runs only when asked for.
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final health = _checked ? ref.watch(appHealthProvider) : null;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Health', style: t.titleMedium)),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _checked = true);
                    ref.invalidate(appHealthProvider);
                  },
                  icon: const Icon(Icons.monitor_heart_outlined),
                  label: Text(_checked ? 'Check again' : 'Check now'),
                ),
              ],
            ),
            if (health != null)
              health.when(
                loading: () => const Padding(
                  padding: EdgeInsets.only(top: Gap.md),
                  child: LinearProgressIndicator(),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.only(top: Gap.sm),
                  child: Text(
                    e is Failure ? e.message : 'The check failed.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                data: (h) => Padding(
                  padding: const EdgeInsets.only(top: Gap.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        h.ok ? 'Healthy' : 'Not healthy',
                        tone: h.ok ? BadgeTone.success : BadgeTone.danger,
                      ),
                      const SizedBox(height: Gap.xs),
                      InfoRow(
                        'Answer',
                        h.statusCode?.toString() ?? 'no answer',
                      ),
                      InfoRow('Time', '${h.latencyMs ?? '-'} ms'),
                      InfoRow('Detail', h.detail),
                      InfoRow('Checked', formatDhakaDateTime(h.checkedAt)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Deployments extends ConsumerWidget {
  const _Deployments();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(deploymentsControllerProvider);
    final t = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deployments', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            async.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(deploymentsControllerProvider),
              ),
              data: (page) => page.items.isEmpty
                  ? const Text('No deployments have been triggered yet.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final d in page.items) ...[
                          const Divider(),
                          _DeploymentSummary(d),
                        ],
                        if (page.hasMore)
                          TextButton(
                            onPressed: ref
                                .read(deploymentsControllerProvider.notifier)
                                .loadMore,
                            child: Text(
                              page.loadingMore ? 'Loading…' : 'Load more',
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
