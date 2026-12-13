import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/domain/entities/catalog_group.dart';
import '../../../catalog_groups/presentation/providers/catalog_groups_providers.dart';
import '../../domain/entities/slider_detail.dart';
import '../../domain/entities/slider_summary.dart';
import '../providers/home_sliders_providers.dart';
import '../widgets/slide_status_badge.dart';

/// The home page slides in display order. Drag to reorder (with no filter),
/// then save the new order.
class HomeSlidersScreen extends ConsumerStatefulWidget {
  const HomeSlidersScreen({super.key});

  @override
  ConsumerState<HomeSlidersScreen> createState() => _HomeSlidersScreenState();
}

class _HomeSlidersScreenState extends ConsumerState<HomeSlidersScreen> {
  /// The order the user dragged into, until saved or undone.
  List<SliderSummary>? _reordered;
  SlideStatus? _filter;
  bool _saving = false;

  Future<void> _saveOrder() async {
    final list = _reordered;
    if (list == null) return;
    setState(() => _saving = true);
    final r = await ref.read(reorderSlidersUseCaseProvider)([
      for (final s in list) (sliderId: s.sliderId, input: s.input),
    ]);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _reordered = null;
    });
    ref.invalidate(homeSlidersListProvider);
    switch (r) {
      case Ok(value: 0):
        AppToast.success(context, 'Order saved');
      case Ok(:final value):
        AppToast.error(
          context,
          '$value slide(s) could not be moved. The list shows what was saved.',
        );
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(homeSlidersListProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/sliders/new'),
        icon: const Icon(Icons.add),
        label: const Text('New slide'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: async.when(
            loading: () => const ListSkeleton(),
            error: (e, _) => ErrorState(
              error: e,
              onRetry: () => ref.invalidate(homeSlidersListProvider),
            ),
            data: _body,
          ),
        ),
      ),
    );
  }

  Widget _body(List<SliderSummary> loaded) {
    if (loaded.isEmpty) {
      return const EmptyState(
        message: 'No slides yet. Add one to show it on the home page.',
        icon: Icons.view_carousel_outlined,
      );
    }
    final now = DateTime.now().toUtc();
    final items = _reordered ?? loaded;
    final counts = <SlideStatus, int>{};
    for (final s in items) {
      counts.update(s.statusAt(now), (n) => n + 1, ifAbsent: () => 1);
    }
    final shown = _filter == null
        ? items
        : [
            for (final s in items)
              if (s.statusAt(now) == _filter) s,
          ];
    final canDrag = _filter == null && !_saving;
    final wide = Breakpoints.isWide(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              for (final st in SlideStatus.values)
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
        if (_filter != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
            child: Text(
              'Clear the filter to drag slides into a new order.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () {
              setState(() => _reordered = null);
              return ref.refresh(homeSlidersListProvider.future);
            },
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
              buildDefaultDragHandles: false,
              itemCount: shown.length,
              onReorderItem: (from, to) {
                if (!canDrag) return;
                final list = [...items];
                final moved = list.removeAt(from);
                list.insert(to, moved);
                final same = [
                  for (var i = 0; i < list.length; i++)
                    list[i].sliderId == loaded[i].sliderId,
                ].every((b) => b);
                setState(() => _reordered = same ? null : list);
              },
              itemBuilder: (context, i) {
                final s = shown[i];
                return Padding(
                  key: ValueKey(s.sliderId),
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: _SlideRow(
                    slide: s,
                    index: i,
                    status: s.statusAt(now),
                    wide: wide,
                    canDrag: canDrag,
                  ),
                );
              },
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
                'The order changed. Saving updates each moved slide.',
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

class _SlideRow extends ConsumerWidget {
  const _SlideRow({
    required this.slide,
    required this.index,
    required this.status,
    required this.wide,
    required this.canDrag,
  });
  final SliderSummary slide;
  final int index;
  final SlideStatus status;
  final bool wide;
  final bool canDrag;

  String _target(WidgetRef ref) {
    final id = slide.entityId;
    switch (slide.link) {
      case SliderLinkType.none:
        return 'No link';
      case SliderLinkType.url:
        return slide.url ?? '-';
      case SliderLinkType.category:
        final hit = ref
            .watch(allCatalogGroupsProvider(GroupKind.category))
            .valueOrNull
            ?.where((c) => c.id == id)
            .firstOrNull;
        return hit?.name ?? 'Category #$id';
      case SliderLinkType.manufacturer:
        final hit = ref
            .watch(allCatalogGroupsProvider(GroupKind.brand))
            .valueOrNull
            ?.where((m) => m.id == id)
            .firstOrNull;
        return hit?.name ?? 'Brand #$id';
      case SliderLinkType.product || SliderLinkType.topic:
        return '${slide.link.label} #$id';
    }
  }

  String get _schedule {
    final s = slide.startDate, e = slide.endDate;
    if (s == null && e == null) return 'Always';
    if (e == null) return 'From ${formatDhakaDateTime(s)}';
    if (s == null) return 'Until ${formatDhakaDateTime(e)}';
    return '${formatDhakaDate(s)} – ${formatDhakaDate(e)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final title = slide.title ?? 'Slide #${slide.sliderId}';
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
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Image.network(
        slide.pictureUrl,
        width: wide ? 132 : 96,
        height: wide ? 52 : 40,
        fit: BoxFit.cover,
        semanticLabel: title,
        errorBuilder: (_, _, _) => Container(
          width: wide ? 132 : 96,
          height: wide ? 52 : 40,
          color: s.surfaceContainerHigh,
          child: Icon(Icons.image_not_supported_outlined, color: s.outline),
        ),
      ),
    );
    final link = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${slide.link.label}  ',
            style: t.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant),
          ),
          TextSpan(text: _target(ref)),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final content = wide
        ? Row(
            children: [
              handle,
              thumb,
              const SizedBox(width: Gap.md),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.textTheme.titleSmall),
                    Text(
                      slide.mobilePictureUrl == null
                          ? 'Phones use the desktop picture'
                          : 'Phone picture set',
                      style: t.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(flex: 3, child: link),
              SizedBox(
                width: 120,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SlideStatusBadge(status),
                ),
              ),
              SizedBox(
                width: 200,
                child: Text(_schedule, style: t.textTheme.bodySmall),
              ),
              const Icon(Icons.chevron_right_rounded),
              const SizedBox(width: Gap.sm),
            ],
          )
        : Row(
            children: [
              handle,
              thumb,
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    link,
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        SlideStatusBadge(status),
                        const SizedBox(width: Gap.sm),
                        Flexible(
                          child: Text(
                            _schedule,
                            style: t.textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.sm),
            ],
          );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/sliders/${slide.sliderId}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
          child: content,
        ),
      ),
    );
  }
}
