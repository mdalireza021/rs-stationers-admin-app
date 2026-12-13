import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/bulk_run.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_district.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/usecases/shipping_use_cases.dart';
import '../providers/shipping_providers.dart';
import '../widgets/charge_format.dart';
import '../../../../core/ui/forms/forms.dart';

/// Which method delivers to each district. Several districts can be assigned
/// to a method, or have theirs removed, at once.
class ShippingDistrictsScreen extends ConsumerStatefulWidget {
  const ShippingDistrictsScreen({
    super.key,
    this.methodId,
    this.unmappedOnly = false,
  });

  /// The filter to open with.
  final int? methodId;
  final bool unmappedOnly;

  @override
  ConsumerState<ShippingDistrictsScreen> createState() =>
      _ShippingDistrictsScreenState();
}

class _ShippingDistrictsScreenState
    extends ConsumerState<ShippingDistrictsScreen> {
  final _search = TextEditingController();
  final _selected = <int>{};
  late int? _methodId = widget.methodId;
  late bool _unmappedOnly = widget.unmappedOnly;
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<ShippingDistrict> _filter(List<ShippingDistrict> all) {
    final q = _search.text.trim().toLowerCase();
    return [
      for (final d in all)
        if ((!_unmappedOnly || !d.mapped) &&
            (_methodId == null || d.shippingMethodId == _methodId) &&
            (q.isEmpty || d.name.toLowerCase().contains(q)))
          d,
    ];
  }

  /// A hidden selection would be easy to change by accident, so a new filter
  /// starts with nothing selected.
  void _setFilter({int? methodId, bool unmappedOnly = false}) => setState(() {
    _methodId = methodId;
    _unmappedOnly = unmappedOnly;
    _selected.clear();
  });

  Future<void> _assign(List<ShippingDistrict> chosen) async {
    final List<ShippingMethod> methods;
    setState(() => _busy = true);
    try {
      methods = await ref.read(shippingMethodsProvider(false).future);
    } catch (e) {
      if (mounted) AppToast.failure(context, e);
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (methods.isEmpty) {
      AppToast.info(context, 'Add a shipping method first.');
      return;
    }
    final method = await showAppDialog<ShippingMethod>(
      context: context,
      builder: (c) => AppDialog(
        title: 'Assign to method',
        flush: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in methods)
              ListTile(
                shape: const RoundedRectangleBorder(),
                contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                title: Text(m.name),
                subtitle: Text(
                  m.active
                      ? formatCharge(m.charge)
                      : '${formatCharge(m.charge)} · Inactive: customers cannot '
                            'check out',
                ),
                onTap: () => Navigator.pop(c, m),
              ),
          ],
        ),
      ),
    );
    if (method == null || !mounted) return;
    final moved = chosen
        .where((d) => d.mapped && d.shippingMethodId != method.shippingMethodId)
        .toList();
    if (moved.isNotEmpty &&
        !await confirmDialog(
          context,
          title: 'Move ${formatDistrictCount(moved.length)}?',
          message: moved.length == 1
              ? '${moved.single.name} moves from '
                    '${moved.single.shippingMethodName} to ${method.name}.'
              : '${formatDistrictCount(moved.length)} move from their current '
                    'method to ${method.name}.',
          confirm: 'Move',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final r = await ref.read(assignDistrictsUseCaseProvider)(
      AssignDistrictsParams(method.shippingMethodId, [
        for (final d in chosen) d.districtId,
      ]),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    invalidateShipping(ref);
    switch (r) {
      case Ok():
        setState(_selected.clear);
        AppToast.success(
          context,
          '${formatDistrictCount(chosen.length)} assigned to ${method.name}',
        );
      case Err(:final failure):
        AppToast.error(
          context,
          [failure.message, ...failure.details].join('. '),
        );
    }
  }

  Future<void> _remove(List<ShippingDistrict> chosen) async {
    final mapped = chosen.where((d) => d.mapped).toList();
    if (mapped.isEmpty) {
      AppToast.info(context, 'None of the selected districts has a method.');
      return;
    }
    if (!await confirmDialog(
      context,
      title: 'Remove the method of ${formatDistrictCount(mapped.length)}?',
      message:
          'Customers there cannot check out until the district has a method.',
      confirm: 'Remove',
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    final remove = ref.read(removeDistrictMethodUseCaseProvider);
    setState(() => _busy = true);
    await runBulk<ShippingDistrict>(
      context,
      title: 'Removing methods',
      items: mapped,
      name: (d) => d.name,
      action: (d) => remove(d.districtId),
      done: 'Methods removed',
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
    invalidateShipping(ref);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(shippingDistrictsProvider);
    final methodList = ref.watch(shippingMethodsProvider(false));
    final methods = methodList.hasValue
        ? methodList.requireValue
        : const <ShippingMethod>[];
    final all = async.hasValue
        ? async.requireValue
        : const <ShippingDistrict>[];
    final chosen = [
      for (final d in all)
        if (_selected.contains(d.districtId)) d,
    ];
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/shipping'),
        ),
        title: const PageTitle('Districts', section: 'Shipping'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => invalidateShipping(ref),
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
      bottomNavigationBar: chosen.isEmpty
          ? null
          : Material(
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
                        onPressed: _busy
                            ? null
                            : () => setState(_selected.clear),
                        icon: const Icon(Icons.close),
                      ),
                      Expanded(child: Text('${chosen.length} selected')),
                      TextButton(
                        onPressed: _busy ? null : () => _remove(chosen),
                        child: const Text('Remove'),
                      ),
                      const SizedBox(width: Gap.xs),
                      FilledButton(
                        onPressed: _busy ? null : () => _assign(chosen),
                        child: const Text('Assign'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: async.when(
            loading: () => const DetailSkeleton(rows: 10),
            error: (e, _) =>
                ErrorState(error: e, onRetry: () => invalidateShipping(ref)),
            data: (all) => RefreshIndicator(
              onRefresh: () => ref.refresh(shippingDistrictsProvider.future),
              child: _list(all, methods),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(List<ShippingDistrict> all, List<ShippingMethod> methods) {
    final shown = _filter(all);
    final shownIds = {for (final d in shown) d.districtId};
    final picked = shownIds.where(_selected.contains).length;
    final s = Theme.of(context).colorScheme;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
      itemCount: shown.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.xs,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: !_unmappedOnly && _methodId == null,
                    onSelected: _busy ? null : (_) => _setFilter(),
                  ),
                  ChoiceChip(
                    label: const Text('Unmapped'),
                    selected: _unmappedOnly,
                    onSelected: _busy
                        ? null
                        : (_) => _setFilter(unmappedOnly: true),
                  ),
                  for (final m in methods)
                    ChoiceChip(
                      label: Text(m.name),
                      selected: _methodId == m.shippingMethodId,
                      onSelected: _busy
                          ? null
                          : (_) => _setFilter(methodId: m.shippingMethodId),
                    ),
                ],
              ),
              const SizedBox(height: Gap.sm),
              AppSearchField(
                controller: _search,
                hint: 'Search districts',
                onChanged: (_) => setState(() {}),
              ),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(Gap.lg),
                  child: Center(child: Text('No district matches.')),
                )
              else
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  tristate: true,
                  value: picked == 0
                      ? false
                      : picked == shown.length
                      ? true
                      : null,
                  onChanged: _busy
                      ? null
                      : (_) => setState(() {
                          if (picked == shown.length) {
                            _selected.removeAll(shownIds);
                          } else {
                            _selected.addAll(shownIds);
                          }
                        }),
                  title: Text('Select all ${shown.length}'),
                ),
            ],
          );
        }
        final d = shown[i - 1];
        return Card(
          margin: const EdgeInsets.only(bottom: Gap.xs),
          child: CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: _selected.contains(d.districtId),
            onChanged: _busy
                ? null
                : (v) => setState(
                    () => v ?? false
                        ? _selected.add(d.districtId)
                        : _selected.remove(d.districtId),
                  ),
            title: Text(d.published ? d.name : '${d.name} (hidden)'),
            subtitle: Text(
              d.mapped ? d.shippingMethodName ?? '' : 'No shipping method',
              style: d.mapped ? null : TextStyle(color: s.error),
            ),
            secondary: d.charge == null ? null : Text(formatCharge(d.charge!)),
          ),
        );
      },
    );
  }
}
