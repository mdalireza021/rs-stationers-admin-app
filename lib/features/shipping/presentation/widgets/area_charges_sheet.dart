import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../directory/domain/entities/city.dart';
import '../../../directory/domain/entities/district_summary.dart';
import '../../../directory/presentation/providers/directory_providers.dart';
import '../../domain/entities/shipping_rate.dart';
import '../../domain/usecases/shipping_use_cases.dart';
import '../providers/shipping_providers.dart';
import 'charge_dialog.dart';
import 'charge_format.dart';

/// The charge of one district and of each of its areas, for one method.
Future<void> showAreaChargesSheet(
  BuildContext context, {
  required int methodId,
  required DistrictSummary district,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.85,
    child: _AreaChargesSheet(methodId: methodId, district: district),
  ),
);

class _AreaChargesSheet extends ConsumerStatefulWidget {
  const _AreaChargesSheet({required this.methodId, required this.district});
  final int methodId;
  final DistrictSummary district;

  @override
  ConsumerState<_AreaChargesSheet> createState() => _AreaChargesSheetState();
}

class _AreaChargesSheetState extends ConsumerState<_AreaChargesSheet> {
  bool _busy = false;

  int get _districtId => widget.district.districtId;

  Future<void> _apply(
    Future<Result<Object?>> Function() change,
    String done,
  ) async {
    setState(() => _busy = true);
    final r = await change();
    if (!mounted) return;
    setState(() => _busy = false);
    ref.invalidate(chargeTableProvider(widget.methodId));
    switch (r) {
      case Ok():
        AppToast.success(context, done);
      case Err(:final failure):
        AppToast.error(
          context,
          failure.details.isEmpty
              ? failure.message
              : '${failure.message} ${failure.details.join(' ')}',
        );
    }
  }

  Future<void> _edit({City? area, ShippingRate? existing}) async {
    final name = area?.name ?? widget.district.name;
    final input = await showChargeDialog(
      context,
      title: 'Charge for $name',
      message: area == null
          ? 'Charged for the whole district, except areas with their own charge.'
          : 'Charged for this area only, instead of the district\'s charge.',
      initial: existing?.rate,
    );
    if (input == null || !mounted) return;
    await _apply(
      () => ref.read(saveChargeUseCaseProvider)(
        SaveChargeParams(
          methodId: widget.methodId,
          districtId: _districtId,
          cityId: area?.cityId,
          rate: input.rate,
          existing: existing,
        ),
      ),
      '$name: ${formatCharge(input.rate)}',
    );
  }

  Future<void> _remove(String name, ShippingRate rate) async {
    if (!await confirmDialog(
      context,
      title: 'Remove the charge for $name?',
      message: rate.isArea
          ? 'The area then uses the district\'s charge, or the default.'
          : 'The district then uses the default charge, or gets no delivery '
                'if there is none. Area charges stay.',
      confirm: 'Remove',
      destructive: true,
    )) {
      return;
    }
    await _apply(
      () => ref.read(deleteChargeUseCaseProvider)(rate.shippingRateId),
      '$name: charge removed',
    );
  }

  @override
  Widget build(BuildContext context) {
    final table = ref.watch(chargeTableProvider(widget.methodId));
    final areas = ref.watch(publishedCitiesProvider(_districtId));
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          child: Text(widget.district.name, style: text.titleLarge),
        ),
        if (_busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: switch ((table, areas)) {
            (AsyncError(:final error), _) ||
            (_, AsyncError(:final error)) => ErrorState(
              error: error,
              onRetry: () {
                ref.invalidate(chargeTableProvider(widget.methodId));
                ref.invalidate(publishedCitiesProvider(_districtId));
              },
            ),
            (AsyncData(value: final t), AsyncData(value: final list)) =>
              _content(t, list),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ],
    );
  }

  Widget _content(ChargeTable t, List<City> areas) {
    final district = t.districtRate(_districtId);
    final districtCharge = t.effective(_districtId);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.lg),
      children: [
        Card(
          child: ListTile(
            title: const Text('Whole district'),
            subtitle: Text(switch (districtCharge.source) {
              ChargeSource.district => 'Own charge',
              ChargeSource.defaultRate => 'No own charge: uses the default',
              _ => 'No own charge and no default: not delivered',
            }),
            trailing: Text(
              describeCharge(districtCharge),
              style: text.titleSmall,
            ),
            onTap: _busy ? null : () => _edit(existing: district),
          ),
        ),
        Wrap(
          spacing: Gap.sm,
          children: [
            FilledButton.tonal(
              onPressed: _busy ? null : () => _edit(existing: district),
              child: Text(district == null ? 'Set district charge' : 'Change'),
            ),
            if (district != null)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _remove(widget.district.name, district),
                child: const Text('Remove'),
              ),
          ],
        ),
        const SizedBox(height: Gap.lg),
        Text('Areas', style: text.titleMedium),
        Text(
          'Give an area its own charge only when it differs from the district.',
          style: text.bodySmall,
        ),
        const SizedBox(height: Gap.sm),
        if (areas.isEmpty)
          const Padding(
            padding: EdgeInsets.all(Gap.md),
            child: Text('This district has no published areas.'),
          ),
        for (final a in areas) _areaRow(t, a),
      ],
    );
  }

  Widget _areaRow(ChargeTable t, City a) {
    final own = t.areaRate(_districtId, a.cityId);
    final charge = t.effective(_districtId, a.cityId);
    final s = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: Gap.xs),
      child: ListTile(
        title: Text(a.name),
        subtitle: Text(switch (charge.source) {
          ChargeSource.area => 'Own charge',
          ChargeSource.district => 'District charge',
          ChargeSource.defaultRate => 'Default charge',
          ChargeSource.none => 'Not delivered',
        }),
        onTap: _busy ? null : () => _edit(area: a, existing: own),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              charge.rate == null ? '—' : formatCharge(charge.rate!),
              style: TextStyle(
                fontWeight: own != null ? FontWeight.w600 : null,
                color: charge.source == ChargeSource.none ? s.error : null,
              ),
            ),
            if (own != null)
              IconButton(
                tooltip: 'Remove area charge',
                onPressed: _busy ? null : () => _remove(a.name, own),
                icon: const Icon(Icons.close),
              )
            else
              const SizedBox(width: Gap.sm),
          ],
        ),
      ),
    );
  }
}
