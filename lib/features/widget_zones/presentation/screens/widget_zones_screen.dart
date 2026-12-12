import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/widget_zone.dart';
import '../providers/widget_zones_providers.dart';
import '../widgets/widget_zone_widgets.dart';

/// The widget zones in display order. Drag to reorder (with no search or
/// filter), then save the new order.
class WidgetZonesScreen extends ConsumerStatefulWidget {
  const WidgetZonesScreen({super.key});

  @override
  ConsumerState<WidgetZonesScreen> createState() => _WidgetZonesScreenState();
}

class _WidgetZonesScreenState extends ConsumerState<WidgetZonesScreen> {
  /// The order the user dragged into, until saved or undone.
  List<WidgetZone>? _reordered;
  ZoneStatus? _filter;
  String _search = '';
  bool _saving = false;

  Future<void> _saveOrder() async {
    final list = _reordered;
    if (list == null || _saving) return;
    setState(() => _saving = true);
    final r = await ref.read(widgetZonesRepositoryProvider).reorder([
      for (final z in list) z.zoneId,
    ]);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (r) {
      case Ok():
        // Keep showing the dragged order until the saved one has loaded.
        ref.invalidate(widgetZonesProvider);
        await ref
            .read(widgetZonesProvider.future)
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

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(widgetZonesProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/widget-zones/new'),
        icon: const Icon(Icons.add),
        label: const Text('New zone'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: async.when(
            skipLoadingOnReload: true,
            loading: () => const ListSkeleton(),
            error: (e, _) => ErrorState(
              error: e,
              onRetry: () => ref.invalidate(widgetZonesProvider),
            ),
            data: _body,
          ),
        ),
      ),
    );
  }

  Widget _body(List<WidgetZone> loaded) {
    if (loaded.isEmpty) {
      return const EmptyState(
        message: 'No widget zones yet. Add one to show products on the app.',
        icon: Icons.widgets_outlined,
      );
    }
    final items = _reordered ?? loaded;
    final counts = <ZoneStatus, int>{};
    for (final z in items) {
      counts.update(z.status, (n) => n + 1, ifAbsent: () => 1);
    }
    final q = _search.trim().toLowerCase();
    final shown = [
      for (final z in items)
        if ((_filter == null || z.status == _filter) &&
            (q.isEmpty ||
                z.name.toLowerCase().contains(q) ||
                z.systemName.toLowerCase().contains(q)))
          z,
    ];
    final filtering = _filter != null || q.isNotEmpty;
    final canDrag = !filtering && !_saving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search by name or system name',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              ChoiceChip(
                label: Text('All ${items.length}'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final st in ZoneStatus.values)
                ChoiceChip(
                  label: Text('${st.label} ${counts[st] ?? 0}'),
                  selected: _filter == st,
                  onSelected: (_) => setState(() => _filter = st),
                ),
            ],
          ),
        ),
        if (_reordered != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
            child: _OrderBar(
              saving: _saving,
              onUndo: () => setState(() => _reordered = null),
              onSave: _saveOrder,
            ),
          ),
        if (filtering)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
            child: Text(
              'Clear the search and filter to drag zones into a new order.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyState(
                  message: 'No zones match',
                  icon: Icons.search_off_rounded,
                )
              : RefreshIndicator(
                  onRefresh: () {
                    setState(() => _reordered = null);
                    return ref.refresh(widgetZonesProvider.future);
                  },
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.md,
                      Gap.md,
                      Gap.md,
                      96,
                    ),
                    buildDefaultDragHandles: false,
                    itemCount: shown.length,
                    onReorderItem: (from, to) {
                      if (!canDrag) return;
                      final list = [...items];
                      list.insert(to, list.removeAt(from));
                      final same = [
                        for (var i = 0; i < list.length; i++)
                          list[i].zoneId == loaded[i].zoneId,
                      ].every((b) => b);
                      setState(() => _reordered = same ? null : list);
                    },
                    itemBuilder: (context, i) => Padding(
                      key: ValueKey(shown[i].zoneId),
                      padding: const EdgeInsets.only(bottom: Gap.sm),
                      child: _ZoneRow(
                        zone: shown[i],
                        index: i,
                        canDrag: canDrag,
                      ),
                    ),
                  ),
                ),
        ),
      ],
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
                'The order changed. Save it to show the zones this way.',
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

class _ZoneRow extends StatelessWidget {
  const _ZoneRow({
    required this.zone,
    required this.index,
    required this.canDrag,
  });
  final WidgetZone zone;
  final int index;
  final bool canDrag;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final handle = canDrag
        ? ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(Gap.sm),
              child: Icon(
                Icons.drag_indicator_rounded,
                color: s.onSurfaceVariant,
                semanticLabel: 'Drag to reorder',
              ),
            ),
          )
        : const SizedBox(width: 40);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/widget-zones/${zone.zoneId}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
          child: Row(
            children: [
              handle,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      zone.name,
                      style: t.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      zone.systemName,
                      style: t.textTheme.bodySmall?.copyWith(
                        color: s.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: Gap.sm,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        zoneStatusBadge(zone.status),
                        Text(zoneCounts(zone), style: t.textTheme.bodySmall),
                        Text(zoneSchedule(zone), style: t.textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
              const SizedBox(width: Gap.sm),
            ],
          ),
        ),
      ),
    );
  }
}
