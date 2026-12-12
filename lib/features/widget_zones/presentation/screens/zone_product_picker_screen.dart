import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../domain/entities/widget_zone.dart';
import '../providers/widget_zones_providers.dart';
import '../widgets/widget_zone_widgets.dart';

/// One request adds at most this many products.
const _addMax = 100;
const _pageSize = 20;

/// Search the catalog and add the chosen products to a zone.
class ZoneProductPickerScreen extends ConsumerStatefulWidget {
  const ZoneProductPickerScreen({super.key, required this.zoneId});
  final int zoneId;

  @override
  ConsumerState<ZoneProductPickerScreen> createState() =>
      _ZoneProductPickerScreenState();
}

class _ZoneProductPickerScreenState
    extends ConsumerState<ZoneProductPickerScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  final _items = <ProductCandidate>[];
  final _chosen = <int, String>{};
  ProductStatus? _status;
  int _page = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _adding = false;
  Object? _error;

  /// Bumped on every restart so a slow older answer cannot overwrite a newer.
  int _epoch = 0;

  int get _id => widget.zoneId;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading && !reset) return;
    final epoch = ++_epoch;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _items.clear();
        _page = 0;
        _hasMore = false;
      }
    });
    final r = await ref
        .read(widgetZonesRepositoryProvider)
        .candidates(
          _id,
          ListParams(
            page: page,
            pageSize: _pageSize,
            query: _search.text,
            extra: {if (_status != null) 'status': _status!.code},
          ),
        );
    if (!mounted || epoch != _epoch) return;
    setState(() {
      _loading = false;
      switch (r) {
        case Ok(:final value):
          _items.addAll(value.items);
          _page = value.pageNumber;
          _hasMore = value.hasMore;
        case Err(:final failure):
          _error = failure;
      }
    });
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _load(reset: true),
    );
  }

  void _toggle(ProductCandidate c) {
    final id = c.product.id;
    setState(() {
      if (_chosen.containsKey(id)) {
        _chosen.remove(id);
      } else if (_chosen.length >= _addMax) {
        AppToast.error(context, 'Add up to $_addMax products at a time');
      } else {
        _chosen[id] = c.product.name;
      }
    });
  }

  Future<void> _add() async {
    if (_adding || _chosen.isEmpty) return;
    setState(() => _adding = true);
    final r = await ref
        .read(widgetZonesRepositoryProvider)
        .addProducts(_id, _chosen.keys.toList());
    if (!mounted) return;
    setState(() => _adding = false);
    switch (r) {
      case Ok():
        invalidateWidgetZones(ref, _id);
        AppToast.success(
          context,
          _chosen.length == 1
              ? 'Product added'
              : '${_chosen.length} products added',
        );
        context.canPop() ? context.pop() : context.go('/widget-zones/$_id');
      case Err(:final failure):
        AppToast.error(
          context,
          [failure.message, ...failure.details].join('\n'),
        );
        // Someone else may have changed the zone: show what is assigned now.
        _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zone = ref.watch(widgetZoneProvider(_id)).valueOrNull;
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(
          'Add products${zone == null ? '' : ' to ${zone.name}'}',
          section: 'Widget zones',
        ),
      ),
      bottomNavigationBar: _chosen.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: FilledButton(
                  onPressed: _adding ? null : _add,
                  child: _adding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _chosen.length == 1
                              ? 'Add 1 product'
                              : 'Add ${_chosen.length} products',
                        ),
                ),
              ),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
                child: TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  decoration: const InputDecoration(
                    hintText: 'Search by name, SKU or barcode',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                child: Wrap(
                  spacing: Gap.sm,
                  children: [
                    ChoiceChip(
                      label: const Text('Any status'),
                      selected: _status == null,
                      onSelected: (_) {
                        setState(() => _status = null);
                        _load(reset: true);
                      },
                    ),
                    for (final s in ProductStatus.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _status == s,
                        onSelected: (_) {
                          setState(() => _status = s);
                          _load(reset: true);
                        },
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                child: Text(
                  'Only active products are shown to customers.',
                  style: t.textTheme.bodySmall,
                ),
              ),
              Expanded(child: _list()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list() {
    if (_items.isEmpty) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      if (_error != null) {
        return ErrorState(error: _error!, onRetry: () => _load(reset: true));
      }
      return const EmptyState(
        message: 'No products match',
        icon: Icons.search_off_rounded,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(Gap.md),
      itemCount: _items.length + (_hasMore || _error != null ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : OutlinedButton(
                      onPressed: _load,
                      child: Text(_error == null ? 'Load more' : 'Retry'),
                    ),
            ),
          );
        }
        return _CandidateRow(
          candidate: _items[i],
          selected: _chosen.containsKey(_items[i].product.id),
          onTap: () => _toggle(_items[i]),
        );
      },
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    required this.candidate,
    required this.selected,
    required this.onTap,
  });
  final ProductCandidate candidate;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = candidate.product;
    final taken = candidate.assigned;
    final subtitle = productSubtitle(p);
    return Card(
      margin: const EdgeInsets.only(bottom: Gap.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: taken ? null : onTap,
        child: Opacity(
          opacity: taken ? 0.6 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.sm,
              vertical: Gap.sm,
            ),
            child: Row(
              children: [
                Checkbox(
                  value: taken || selected,
                  onChanged: taken ? null : (_) => onTap(),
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
                            p.status.label,
                            tone: productStatusTone(p.status),
                          ),
                          if (taken)
                            const StatusBadge('In zone', tone: BadgeTone.info),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
