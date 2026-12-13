import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/widget_zone.dart';
import '../providers/widget_zones_providers.dart';
import '../widgets/widget_zone_widgets.dart';
import '../../../../core/ui/forms/forms.dart';

/// One widget zone: its settings and its products. Drag the products to
/// reorder them, then save the new order.
class WidgetZoneDetailsScreen extends ConsumerStatefulWidget {
  const WidgetZoneDetailsScreen({super.key, required this.zoneId});
  final int zoneId;

  @override
  ConsumerState<WidgetZoneDetailsScreen> createState() =>
      _WidgetZoneDetailsScreenState();
}

class _WidgetZoneDetailsScreenState
    extends ConsumerState<WidgetZoneDetailsScreen> {
  bool _busy = false;

  /// The order the user dragged into, until saved or undone.
  List<ZoneProduct>? _reordered;

  int get _id => widget.zoneId;

  /// Runs one change at a time; a second tap while it runs does nothing.
  Future<bool> _change<T>(
    Future<Result<T>> Function() call,
    String success,
  ) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final ok = await runAction(context, call(), success: success);
    if (!mounted) return ok;
    setState(() => _busy = false);
    if (ok) invalidateWidgetZones(ref, _id);
    return ok;
  }

  Future<void> _toggle(WidgetZone z) async {
    final activate = !z.isActive;
    final confirmed = await confirmDialog(
      context,
      title: activate ? 'Activate zone' : 'Deactivate zone',
      message: activate
          ? '"${z.name}" will be shown to customers inside its dates.'
          : '"${z.name}" will be hidden from customers. It keeps its products.',
      confirm: activate ? 'Activate' : 'Deactivate',
      icon: activate ? Icons.check_circle_outline : Icons.pause_circle_outline,
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => ref.read(widgetZonesRepositoryProvider).setActive(_id, activate),
      activate ? 'Zone activated' : 'Zone deactivated',
    );
  }

  Future<void> _delete(WidgetZone z) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Delete zone',
      message:
          '"${z.name}" and its product list will be deleted. The products '
          'stay in the catalog. This cannot be undone.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed || !mounted || _busy) return;
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      ref.read(widgetZonesRepositoryProvider).delete(_id),
      success: 'Zone deleted',
    );
    if (!mounted) return;
    if (ok) {
      ref.invalidate(widgetZonesProvider);
      context.go('/widget-zones');
    } else {
      setState(() => _busy = false);
    }
  }

  Future<void> _saveOrder(List<ZoneProduct> list) async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await ref.read(widgetZonesRepositoryProvider).reorderProducts(
      _id,
      [for (final p in list) p.id],
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        // Keep showing the dragged order until the saved one has loaded.
        invalidateWidgetZones(ref, _id);
        await ref
            .read(zoneProductsProvider(_id).future)
            .then((_) {}, onError: (_) {});
        if (!mounted) return;
        setState(() => _reordered = null);
        AppToast.success(context, 'Order saved');
      case Err(:final failure):
        // Keep the dragged order so the user can try again.
        AppToast.error(
          context,
          [failure.message, ...failure.details].join('\n'),
        );
    }
  }

  Future<void> _remove(ZoneProduct p) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Remove product',
      message:
          '"${p.product.name}" will be taken out of this zone. It stays '
          'in the catalog.',
      confirm: 'Remove',
      destructive: true,
      icon: Icons.remove_circle_outline,
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => ref.read(widgetZonesRepositoryProvider).removeProduct(_id, p.id),
      'Product removed',
    );
  }

  Future<void> _move(ZoneProduct p, int count) async {
    final place = await showAppDialog<int>(
      context: context,
      builder: (_) => _MoveDialog(current: p.position + 1, count: count),
    );
    if (place == null || place == p.position + 1 || !mounted) return;
    await _change(
      () => ref
          .read(widgetZonesRepositoryProvider)
          .moveProduct(_id, p.id, place - 1),
      'Product moved',
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(widgetZoneProvider(_id));
    final zone = async.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/widget-zones'),
        ),
        title: PageTitle(zone?.name ?? 'Widget zone', section: 'Widget zones'),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
        actions: [
          if (zone != null)
            PopupMenuButton<String>(
              enabled: !_busy,
              tooltip: 'Actions',
              onSelected: (a) => switch (a) {
                'edit' => context.push('/widget-zones/$_id/edit'),
                'toggle' => _toggle(zone),
                _ => _delete(zone),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(zone.isActive ? 'Deactivate' : 'Activate'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const DetailSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(widgetZoneProvider(_id)),
        ),
        data: _body,
      ),
    );
  }

  Widget _body(WidgetZone zone) {
    final products = ref.watch(zoneProductsProvider(_id));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
        child: products.when(
          skipLoadingOnReload: true,
          loading: () => const ListSkeleton(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(zoneProductsProvider(_id)),
          ),
          data: (loaded) => _products(zone, loaded),
        ),
      ),
    );
  }

  Widget _products(WidgetZone zone, List<ZoneProduct> loaded) {
    final items = _reordered ?? loaded;
    final pending = _reordered != null;
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _reordered = null);
        invalidateWidgetZones(ref, _id);
        await ref.read(zoneProductsProvider(_id).future);
      },
      child: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
        buildDefaultDragHandles: false,
        header: Padding(
          padding: const EdgeInsets.only(bottom: Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ZoneCard(zone: zone, busy: _busy, onToggle: () => _toggle(zone)),
              const SizedBox(height: Gap.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Products (${items.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _busy || pending
                        ? null
                        : () => context.push('/widget-zones/$_id/add-products'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add products'),
                  ),
                ],
              ),
              if (pending) ...[
                const SizedBox(height: Gap.md),
                _OrderBar(
                  saving: _busy,
                  onUndo: () => setState(() => _reordered = null),
                  onSave: () => _saveOrder(items),
                ),
              ],
            ],
          ),
        ),
        itemCount: items.length,
        onReorderItem: (from, to) {
          if (_busy) return;
          final list = [...items];
          list.insert(to, list.removeAt(from));
          final same = [
            for (var i = 0; i < list.length; i++) list[i].id == loaded[i].id,
          ].every((b) => b);
          setState(() => _reordered = same ? null : list);
        },
        footer: items.isEmpty
            ? const Padding(
                padding: EdgeInsets.only(top: Gap.lg),
                child: EmptyState(
                  message: 'No products in this zone yet.',
                  icon: Icons.inventory_2_outlined,
                ),
              )
            : null,
        itemBuilder: (context, i) => Padding(
          key: ValueKey(items[i].id),
          padding: const EdgeInsets.only(bottom: Gap.sm),
          child: _ProductRow(
            item: items[i],
            index: i,
            enabled: !_busy,
            canAct: !pending,
            onMove: () => _move(items[i], items.length),
            onRemove: () => _remove(items[i]),
          ),
        ),
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.zone,
    required this.busy,
    required this.onToggle,
  });
  final WidgetZone zone;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.copyWith(
      color: t.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                zoneStatusBadge(zone.status),
                const Spacer(),
                Text('Active', style: t.textTheme.labelMedium),
                Switch(
                  value: zone.isActive,
                  onChanged: busy ? null : (_) => onToggle(),
                ),
              ],
            ),
            Text(zone.systemName, style: t.textTheme.titleSmall),
            if (zone.description != null) ...[
              const SizedBox(height: Gap.xs),
              Text(zone.description!),
            ],
            const SizedBox(height: Gap.sm),
            Text(zoneSchedule(zone), style: muted),
            Text('Display order ${zone.displayOrder}', style: muted),
            if (zone.unavailableCount > 0) ...[
              const SizedBox(height: Gap.sm),
              Row(
                children: [
                  Icon(
                    Icons.visibility_off_outlined,
                    size: IconSizes.sm,
                    color: context.appColors.onWarningContainer,
                  ),
                  const SizedBox(width: Gap.xs),
                  Expanded(
                    child: Text(
                      '${zone.unavailableCount} of ${zone.productCount} '
                      'products are not active, so customers do not see them.',
                      style: t.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderBar extends StatelessWidget {
  const _OrderBar({
    required this.saving,
    required this.onUndo,
    required this.onSave,
  });
  final bool saving;
  final VoidCallback onUndo;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: c.warningContainer,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md,
          vertical: Gap.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'The order changed. Save it to show the products this way.',
                style: TextStyle(color: c.onWarningContainer),
              ),
            ),
            TextButton(
              onPressed: saving ? null : onUndo,
              child: const Text('Undo'),
            ),
            const SizedBox(width: Gap.sm),
            FilledButton(
              onPressed: saving ? null : onSave,
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save order'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.item,
    required this.index,
    required this.enabled,
    required this.canAct,
    required this.onMove,
    required this.onRemove,
  });
  final ZoneProduct item;
  final int index;
  final bool enabled;

  /// False while an unsaved order is on screen: moving or removing then would
  /// act on positions the server does not have.
  final bool canAct;
  final VoidCallback onMove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = item.product;
    final subtitle = productSubtitle(p);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.sm),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: const EdgeInsets.all(Gap.sm),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: t.colorScheme.onSurfaceVariant,
                  semanticLabel: 'Drag to reorder',
                ),
              ),
            ),
            SizedBox(
              width: 24,
              child: Text('${index + 1}', style: t.textTheme.labelMedium),
            ),
            ProductThumb(p.imageUrl),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: t.textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: t.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: Gap.sm,
                    children: [
                      StatusBadge(
                        item.isAvailable
                            ? 'Shown'
                            : 'Hidden · ${p.status.label}',
                        tone: item.isAvailable
                            ? BadgeTone.success
                            : productStatusTone(p.status),
                      ),
                      Text(
                        '${p.availableQty} in stock',
                        style: t.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              enabled: enabled && canAct,
              tooltip: canAct ? 'Actions' : 'Save or undo the new order first',
              onSelected: (a) => a == 'move' ? onMove() : onRemove(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'move', child: Text('Move to position')),
                PopupMenuItem(value: 'remove', child: Text('Remove')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a place from 1 to [count]; pops the number, or null.
class _MoveDialog extends StatefulWidget {
  const _MoveDialog({required this.current, required this.count});
  final int current, count;

  @override
  State<_MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<_MoveDialog> {
  late final _text = TextEditingController(text: '${widget.current}');
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_text.text.trim());
    if (n == null || n < 1 || n > widget.count) {
      setState(() => _error = 'Enter a number from 1 to ${widget.count}');
      return;
    }
    Navigator.of(context).pop(n);
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Move to position',
    subtitle: '1 is first, ${widget.count} is last.',
    content: AppTextField(
      controller: _text,
      label: 'Position',
      autofocus: true,
      numeric: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      serverError: _error,
      onFieldSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Move')),
    ],
  );
}
