import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import '../providers/shipping_providers.dart';
import '../widgets/charge_format.dart';
import '../widgets/method_actions.dart';
import '../widgets/shipping_method_dialog.dart';

/// Shipping methods: one charge each, delivering to the districts assigned.
class ShippingScreen extends ConsumerStatefulWidget {
  const ShippingScreen({super.key});

  @override
  ConsumerState<ShippingScreen> createState() => _ShippingScreenState();
}

class _ShippingScreenState extends ConsumerState<ShippingScreen> {
  bool _showArchived = false;

  /// The method whose switch is being saved.
  int? _saving;

  Future<void> _setActive(ShippingMethod m, bool active) async {
    if (!active && !await confirmDeactivate(context, m)) return;
    if (!mounted) return;
    setState(() => _saving = m.shippingMethodId);
    final r = await ref.read(setShippingMethodActiveUseCaseProvider)((
      m.shippingMethodId,
      active,
    ));
    if (!mounted) return;
    setState(() => _saving = null);
    invalidateShipping(ref);
    if (r case Err(:final failure)) AppToast.failure(context, failure);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(shippingMethodsProvider(_showArchived));
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final m = await showShippingMethodDialog(context);
          if (m != null && context.mounted) {
            context.push('/shipping/${m.shippingMethodId}');
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add method'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: async.when(
            loading: () => const ListSkeleton(),
            error: (e, _) =>
                ErrorState(error: e, onRetry: () => invalidateShipping(ref)),
            data: (methods) => RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(shippingMethodsProvider(_showArchived).future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
                children: [
                  Wrap(
                    spacing: Gap.sm,
                    runSpacing: Gap.sm,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => context.push('/shipping/districts'),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Districts'),
                      ),
                      FilterChip(
                        label: const Text('Show archived'),
                        selected: _showArchived,
                        onSelected: (v) => setState(() => _showArchived = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.sm),
                  if (methods.isEmpty)
                    const EmptyState(
                      message:
                          'No shipping methods yet. Add one, then assign '
                          'districts to it.',
                      icon: Icons.local_shipping_outlined,
                    ),
                  for (final m in methods)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.sm),
                      child: _card(m),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(ShippingMethod m) => ListCard(
    title: m.name,
    subtitle:
        '${formatCharge(m.charge)} · ${formatDistrictCount(m.districtCount)}',
    onTap: () => context.push('/shipping/${m.shippingMethodId}'),
    trailing: m.archived
        ? const StatusBadge('Archived')
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!m.active)
                const Padding(
                  padding: EdgeInsets.only(right: Gap.xs),
                  child: StatusBadge('Inactive', tone: BadgeTone.warning),
                ),
              Semantics(
                label: 'Active',
                child: Switch(
                  value: m.active,
                  onChanged: _saving == null ? (v) => _setActive(m, v) : null,
                ),
              ),
            ],
          ),
  );
}
