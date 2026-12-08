import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/bulk_run.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../directory/domain/entities/district_summary.dart';
import '../../../directory/presentation/providers/directory_providers.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/entities/shipping_rate.dart';
import '../../domain/usecases/shipping_use_cases.dart';
import '../providers/shipping_providers.dart';
import '../widgets/area_charges_sheet.dart';
import '../widgets/charge_dialog.dart';
import '../widgets/charge_format.dart';

/// Where one shipping method delivers and what it charges: the default, each
/// district (several at once), and areas with a charge of their own.
class ShippingChargesScreen extends ConsumerStatefulWidget {
  const ShippingChargesScreen({super.key, required this.methodId});
  final int methodId;

  @override
  ConsumerState<ShippingChargesScreen> createState() =>
      _ShippingChargesScreenState();
}

class _ShippingChargesScreenState extends ConsumerState<ShippingChargesScreen> {
  final _search = TextEditingController();
  final _selected = <int>{};
  bool _busy = false;

  int get _methodId => widget.methodId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(chargeTableProvider(_methodId));

  /// Runs a change, reloads the charges and reports the outcome.
  Future<bool> _apply(
    Future<Result<Object?>> Function() change,
    String done,
  ) async {
    setState(() => _busy = true);
    final r = await change();
    if (!mounted) return false;
    setState(() => _busy = false);
    _reload();
    switch (r) {
      case Ok():
        AppToast.success(context, done);
        return true;
      case Err(:final failure):
        AppToast.error(
          context,
          failure.details.isEmpty
              ? failure.message
              : '${failure.message} ${failure.details.join(' ')}',
        );
        return false;
    }
  }

  Future<void> _editDefault(ChargeTable table) async {
    final existing = table.defaultRate;
    final input = await showChargeDialog(
      context,
      title: existing == null ? 'Set default charge' : 'Change default charge',
      message:
          'Charged wherever no district or area has a charge of its own. '
          'Without it, the method delivers only to places with a charge.',
      initial: existing?.rate,
    );
    if (input == null || !mounted) return;
    await _apply(
      () => ref.read(saveChargeUseCaseProvider)(
        SaveChargeParams(
          methodId: _methodId,
          rate: input.rate,
          existing: existing,
        ),
      ),
      'Default charge saved',
    );
  }

  Future<void> _removeDefault(ShippingRate rate) async {
    if (!await confirmDialog(
      context,
      title: 'Remove default charge?',
      message:
          'Places without a district or area charge will no longer get this '
          'delivery method.',
      confirm: 'Remove',
      destructive: true,
    )) {
      return;
    }
    await _apply(
      () => ref.read(deleteChargeUseCaseProvider)(rate.shippingRateId),
      'Default charge removed',
    );
  }

  Future<void> _setSelected(List<DistrictSummary> districts) async {
    final chosen = [
      for (final d in districts)
        if (_selected.contains(d.districtId)) d,
    ];
    if (chosen.isEmpty) return;
    final input = await showChargeDialog(
      context,
      title: chosen.length == 1
          ? 'Charge for ${chosen.single.name}'
          : 'Charge for ${chosen.length} districts',
      offerReplaceAreas: true,
    );
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    final r = await ref.read(setDistrictChargesUseCaseProvider)(
      SetDistrictChargesParams(
        methodId: _methodId,
        districtIds: [for (final d in chosen) d.districtId],
        rate: input.rate,
        removeAreaRates: input.removeAreaRates,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
    switch (r) {
      case Ok(:final value):
        setState(_selected.clear);
        final removed = value.removedAreaRates;
        AppToast.success(
          context,
          '${formatCharge(input.rate)} set for ${value.rates.length} '
          '${value.rates.length == 1 ? 'district' : 'districts'}'
          '${removed > 0 ? '; $removed area ${removed == 1 ? 'charge' : 'charges'} removed' : ''}.',
        );
      case Err(:final failure):
        AppToast.error(
          context,
          failure.details.isEmpty
              ? failure.message
              : '${failure.message} ${failure.details.join(' ')}',
        );
    }
  }

  Future<void> _removeSelected(
    List<DistrictSummary> districts,
    ChargeTable table,
  ) async {
    final withCharge = [
      for (final d in districts)
        if (_selected.contains(d.districtId) &&
            table.districtRate(d.districtId) != null)
          d,
    ];
    if (withCharge.isEmpty) {
      AppToast.info(
        context,
        'None of the selected districts has a charge of its own.',
      );
      return;
    }
    if (!await confirmDialog(
      context,
      title:
          'Remove ${withCharge.length} district '
          '${withCharge.length == 1 ? 'charge' : 'charges'}?',
      message:
          'These districts then use the default charge, or get no delivery if '
          'there is none. Area charges stay.',
      confirm: 'Remove',
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    final delete = ref.read(deleteChargeUseCaseProvider);
    await runBulk<DistrictSummary>(
      context,
      title: 'Removing district charges',
      items: withCharge,
      name: (d) => d.name,
      action: (d) => delete(table.districtRate(d.districtId)!.shippingRateId),
      done: 'District charges removed',
    );
    if (!mounted) return;
    setState(_selected.clear);
    _reload();
  }

  void _openDistrict(DistrictSummary d) =>
      showAreaChargesSheet(context, methodId: _methodId, district: d);

  @override
  Widget build(BuildContext context) {
    final methods = ref.watch(shippingListProvider).value ?? const [];
    final method = methods
        .where((m) => m.shippingMethodId == _methodId)
        .firstOrNull;
    final table = ref.watch(chargeTableProvider(_methodId));
    final districts = ref.watch(publishedDistrictsProvider);
    final loaded = table.hasValue && districts.hasValue;
    final shown = loaded
        ? _filter(districts.requireValue)
        : const <DistrictSummary>[];

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/shipping'),
        ),
        title: PageTitle(
          method?.name ?? 'Delivery charges',
          section: 'Shipping',
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              _reload();
              ref.invalidate(publishedDistrictsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      bottomNavigationBar: loaded && _selected.isNotEmpty
          ? _SelectionBar(
              count: _selected.length,
              busy: _busy,
              onClear: () => setState(_selected.clear),
              onRemove: () =>
                  _removeSelected(districts.requireValue, table.requireValue),
              onSet: () => _setSelected(districts.requireValue),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: switch ((table, districts)) {
            (AsyncError(:final error), _) ||
            (_, AsyncError(:final error)) => ErrorState(
              error: error,
              onRetry: () {
                _reload();
                ref.invalidate(publishedDistrictsProvider);
              },
            ),
            _ when !loaded => const DetailSkeleton(rows: 10),
            _ => RefreshIndicator(
              onRefresh: () {
                ref.invalidate(publishedDistrictsProvider);
                return ref.refresh(chargeTableProvider(_methodId).future);
              },
              child: _list(
                method,
                table.requireValue,
                districts.requireValue,
                shown,
              ),
            ),
          },
        ),
      ),
    );
  }

  List<DistrictSummary> _filter(List<DistrictSummary> all) {
    final q = _search.text.trim().toLowerCase();
    return q.isEmpty
        ? all
        : [
            for (final d in all)
              if (d.name.toLowerCase().contains(q)) d,
          ];
  }

  Widget _list(
    ShippingMethod? method,
    ChargeTable table,
    List<DistrictSummary> all,
    List<DistrictSummary> shown,
  ) {
    final shownIds = {for (final d in shown) d.districtId};
    final picked = shownIds.where(_selected.contains).length;
    final allValue = picked == 0
        ? false
        : picked == shown.length
        ? true
        : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
      children: [
        if (method != null && !method.active)
          Card(
            margin: const EdgeInsets.only(bottom: Gap.sm),
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: const ListTile(
              leading: Icon(Icons.visibility_off_outlined),
              title: Text('This method is inactive'),
              subtitle: Text(
                'Customers do not see it. Turn it on from the shipping list.',
              ),
            ),
          ),
        _DefaultCard(
          rate: table.defaultRate,
          busy: _busy,
          onEdit: () => _editDefault(table),
          onRemove: table.defaultRate == null
              ? null
              : () => _removeDefault(table.defaultRate!),
        ),
        const SizedBox(height: Gap.lg),
        Text('Districts', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          'An area with its own charge uses it; otherwise its district\'s '
          'charge; otherwise the default.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Gap.sm),
        TextField(
          controller: _search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search districts',
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (all.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: Gap.lg),
            child: EmptyState(
              message:
                  'No published districts. Add them under Districts & cities.',
              icon: Icons.map_outlined,
            ),
          )
        else ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            tristate: true,
            value: allValue,
            onChanged: shown.isEmpty || _busy
                ? null
                : (_) => setState(() {
                    if (picked == shown.length) {
                      _selected.removeAll(shownIds);
                    } else {
                      _selected.addAll(shownIds);
                    }
                  }),
            title: Text(
              _search.text.trim().isEmpty
                  ? 'Select all ${shown.length}'
                  : 'Select all ${shown.length} shown',
            ),
          ),
          for (final d in shown)
            _DistrictRow(
              district: d,
              charge: table.effective(d.districtId),
              areaCharges: table.areaRateCount(d.districtId),
              selected: _selected.contains(d.districtId),
              onSelected: _busy
                  ? null
                  : (v) => setState(
                      () => v
                          ? _selected.add(d.districtId)
                          : _selected.remove(d.districtId),
                    ),
              onTap: () => _openDistrict(d),
            ),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.lg),
              child: Center(child: Text('No district matches the search.')),
            ),
        ],
      ],
    );
  }
}

class _DefaultCard extends StatelessWidget {
  const _DefaultCard({
    required this.rate,
    required this.busy,
    required this.onEdit,
    this.onRemove,
  });
  final ShippingRate? rate;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Default charge', style: text.titleMedium),
            const SizedBox(height: Gap.xs),
            Text(
              rate == null ? 'Not set' : formatCharge(rate!.rate),
              style: text.headlineSmall,
            ),
            const SizedBox(height: Gap.xs),
            Text(
              rate == null
                  ? 'Delivers only to districts and areas that have a charge.'
                  : 'Charged wherever no district or area has its own charge.',
              style: text.bodySmall,
            ),
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.sm,
              children: [
                FilledButton.tonal(
                  onPressed: busy ? null : onEdit,
                  child: Text(rate == null ? 'Set default' : 'Change'),
                ),
                if (onRemove != null)
                  TextButton(
                    onPressed: busy ? null : onRemove,
                    child: const Text('Remove'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DistrictRow extends StatelessWidget {
  const _DistrictRow({
    required this.district,
    required this.charge,
    required this.areaCharges,
    required this.selected,
    required this.onSelected,
    required this.onTap,
  });
  final DistrictSummary district;
  final EffectiveCharge charge;
  final int areaCharges;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final own = charge.source == ChargeSource.district;
    final areas = areaCharges == 0
        ? null
        : '$areaCharges ${areaCharges == 1 ? 'area has' : 'areas have'} '
              'own charge';
    return Card(
      margin: const EdgeInsets.only(bottom: Gap.xs),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Checkbox(
                value: selected,
                onChanged: onSelected == null
                    ? null
                    : (v) => onSelected!(v ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      district.name,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (areas != null)
                      Text(areas, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Text(
                describeCharge(charge),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: own
                      ? s.onSurface
                      : charge.source == ChargeSource.none
                      ? s.error
                      : s.onSurfaceVariant,
                  fontWeight: own ? FontWeight.w600 : null,
                ),
              ),
              const Icon(Icons.chevron_right),
              const SizedBox(width: Gap.xs),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.busy,
    required this.onClear,
    required this.onRemove,
    required this.onSet,
  });
  final int count;
  final bool busy;
  final VoidCallback onClear, onRemove, onSet;

  @override
  Widget build(BuildContext context) => Material(
    elevation: 6,
    color: Theme.of(context).colorScheme.surfaceContainer,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md,
          vertical: Gap.sm,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Clear selection',
              onPressed: busy ? null : onClear,
              icon: const Icon(Icons.close),
            ),
            Expanded(child: Text('$count selected')),
            TextButton(
              onPressed: busy ? null : onRemove,
              child: const Text('Remove charge'),
            ),
            const SizedBox(width: Gap.xs),
            FilledButton(
              onPressed: busy ? null : onSet,
              child: const Text('Set charge'),
            ),
          ],
        ),
      ),
    ),
  );
}
