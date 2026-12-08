import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/paged.dart';
import '../config.dart';
import '../error/failures.dart';
import 'data_table.dart';
import 'tokens.dart';
import 'widgets.dart';

export 'data_table.dart';

/// Scroll positions of the lists, kept while the user visits other sections
/// (each route has its own bucket, which dies with it).
final _scrollMemoryProvider = Provider((ref) => PageStorageBucket());

/// How a list moves through its results.
///
/// - [infinite]: pages are appended as the user scrolls (phones).
/// - [paged]: one page at a time with page controls (tables on wide screens).
enum PageMode { infinite, paged }

/// Page sizes offered in paged mode; the API allows up to 100.
const pageSizeOptions = [20, 50, 100];

/// What the list screen shows for the current page of results.
class PagedState<T> {
  const PagedState({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.totalCount,
    this.totalPages = 1,
    this.pageSize = AppConfig.defaultPageSize,
    this.loadingMore = false,
    this.moreError,
  });

  final List<T> items;
  final int page;
  final bool hasMore;
  final int totalCount;
  final int totalPages;
  final int pageSize;
  final bool loadingMore;
  final Object? moreError;

  PagedState<T> copyWith({
    bool? loadingMore,
    Object? moreError,
    bool clearError = false,
  }) => PagedState(
    items: items,
    page: page,
    hasMore: hasMore,
    totalCount: totalCount,
    totalPages: totalPages,
    pageSize: pageSize,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearError ? null : (moreError ?? this.moreError),
  );
}

/// Base notifier for every paged admin list: search, filters, refresh, and
/// either load-more (infinite) or page-by-page (paged) navigation.
abstract class PagedController<T> extends AsyncNotifier<PagedState<T>> {
  /// Calls the use case. Throws a [Failure] on error.
  Future<Paged<T>> fetch(ListParams params);

  /// Filters applied before the user touches anything.
  Map<String, String> get initialFilters => const {};

  // Kept across rebuilds: saving an item invalidates the list, and the
  // search box and chips on screen must still describe what is listed.
  String _query = '';
  late Map<String, String> _filters = {...initialFilters};
  PageMode _mode = PageMode.infinite;
  int _pageSize = AppConfig.defaultPageSize;

  /// Bumped whenever the list restarts (refresh, search, filter, page jump)
  /// so a slow response for an older request cannot overwrite a newer one.
  int _epoch = 0;

  String get query => _query;
  Map<String, String> get filters => _filters;
  PageMode get mode => _mode;
  int get pageSize => _pageSize;

  /// The search and filters on screen, for an export of the same rows.
  ListParams get currentParams =>
      ListParams(pageSize: _pageSize, query: _query, extra: _filters);

  /// The page last asked for, so [retry] can ask again.
  int _requested = 1;

  @override
  Future<PagedState<T>> build() {
    _requested = 1;
    return _load(1);
  }

  Future<PagedState<T>> _load(int page) async {
    final p = await fetch(
      ListParams(
        page: page,
        pageSize: _pageSize,
        query: _query,
        extra: _filters,
      ),
    );
    return PagedState(
      items: p.items,
      page: p.pageNumber,
      hasMore: p.hasMore,
      totalCount: p.totalCount,
      totalPages: p.totalPages < 1 ? 1 : p.totalPages,
      pageSize: _pageSize,
    );
  }

  /// Loads [page] in place of what is shown, keeping it visible meanwhile.
  Future<void> _replaceWith(int page) async {
    final epoch = ++_epoch;
    _requested = page;
    state = AsyncLoading<PagedState<T>>().copyWithPrevious(state);
    final result = await AsyncValue.guard(() => _load(page));
    if (epoch == _epoch) state = result;
  }

  Future<void> refresh() => _replaceWith(1);

  /// Repeats the request that failed.
  Future<void> retry() => _replaceWith(_requested);

  /// Reloads the page on screen (paged mode) or the list from the top.
  Future<void> reload() => _replaceWith(
    _mode == PageMode.paged ? (state.valueOrNull?.page ?? 1) : 1,
  );

  Future<void> search(String q) {
    _query = q;
    return refresh();
  }

  Future<void> setFilter(String key, String? value) {
    _filters = {..._filters};
    value == null ? _filters.remove(key) : _filters[key] = value;
    return refresh();
  }

  /// Switches between infinite and paged; search and filters are kept.
  Future<void> setMode(PageMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    if (mode == PageMode.infinite) _pageSize = AppConfig.defaultPageSize;
    // An infinite list holds pages 1..n; paged mode shows page 1 alone.
    final cur = state.valueOrNull;
    if (cur == null &&
        state.isLoading &&
        _pageSize == AppConfig.defaultPageSize) {
      return; // The first load is on its way and fits both modes.
    }
    if (cur != null && cur.page == 1 && cur.pageSize == _pageSize) {
      if (cur.loadingMore) {
        _epoch++;
        state = AsyncData(cur.copyWith(loadingMore: false));
      }
      return;
    }
    await refresh();
  }

  Future<void> goToPage(int page) {
    final total = state.valueOrNull?.totalPages ?? 1;
    return _replaceWith(page.clamp(1, total));
  }

  Future<void> setPageSize(int size) {
    if (size == _pageSize) return Future.value();
    _pageSize = size;
    return refresh();
  }

  Future<void> loadMore() async {
    // After a failed search the rows on screen belong to the old one.
    if (_mode == PageMode.paged || state.isLoading || state.hasError) return;
    final cur = state.valueOrNull;
    if (cur == null || !cur.hasMore || cur.loadingMore) return;
    final epoch = _epoch;
    state = AsyncData(cur.copyWith(loadingMore: true, clearError: true));
    try {
      final next = await _load(cur.page + 1);
      if (epoch != _epoch) return;
      state = AsyncData(
        PagedState(
          items: [...cur.items, ...next.items],
          page: next.page,
          hasMore: next.hasMore,
          totalCount: next.totalCount,
          totalPages: next.totalPages,
          pageSize: next.pageSize,
        ),
      );
    } catch (e) {
      if (epoch != _epoch) return;
      state = AsyncData(cur.copyWith(loadingMore: false, moreError: e));
    }
  }
}

/// One filter shown as a row of chips above the list.
class FilterSpec {
  const FilterSpec({
    required this.key,
    required this.label,
    required this.options,
    this.required = false,
    this.compact = false,
  });
  final String key;
  final String label;

  /// Shown as a dropdown button beside the other compact filters instead of
  /// a row of chips: for long option lists such as categories.
  final bool compact;

  /// value -> label
  final Map<String, String> options;

  /// A required filter has no "All" chip (the API needs a value).
  final bool required;
}

/// An action on the rows ticked in a [PagedListScreen] table.
class BulkAction<T> {
  const BulkAction(this.label, this.run, {this.icon, this.destructive = false});
  final String label;
  final IconData? icon;
  final bool destructive;

  /// Runs on the ticked rows; the selection is cleared afterwards.
  final Future<void> Function(List<T> rows) run;
}

/// Lets the table's rows be ticked for [actions]. [id] must be stable.
class RowSelection<T> {
  const RowSelection({required this.id, required this.actions});
  final Object Function(T row) id;
  final List<BulkAction<T>> actions;
}

/// A searchable, filterable list on top of a [PagedController].
///
/// On phones (or without [columns]) it is an infinitely scrolling list of
/// [itemBuilder] cards. On wide screens with [columns] it becomes a table
/// with page numbers and a page-size picker. Search and filters survive the
/// switch.
class PagedListScreen<T> extends ConsumerStatefulWidget {
  const PagedListScreen({
    super.key,
    required this.provider,
    required this.itemBuilder,
    this.searchHint,
    this.filters = const [],
    this.emptyMessage = 'Nothing found',
    this.emptyIcon = Icons.inbox_outlined,
    this.columns,
    this.onRowTap,
    this.actions = const [],
    this.selection,
  });

  /// Tick boxes and a bulk-action bar on the wide table.
  final RowSelection<T>? selection;

  final AsyncNotifierProvider<PagedController<T>, PagedState<T>> provider;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String? searchHint;
  final List<FilterSpec> filters;
  final String emptyMessage;
  final IconData emptyIcon;

  /// Table columns for wide screens. Null keeps the card list everywhere.
  final List<TableColumnSpec<T>>? columns;
  final ValueChanged<T>? onRowTap;

  /// Buttons beside the search box (for example Export).
  final List<Widget> actions;

  @override
  ConsumerState<PagedListScreen<T>> createState() => _PagedListScreenState<T>();
}

class _PagedListScreenState<T> extends ConsumerState<PagedListScreen<T>> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  bool _showTop = false;

  /// Ticked rows by id, across pages.
  final Map<Object, T> _selected = {};
  final Set<String> _hidden = {};
  bool _bulkBusy = false;

  void _toggle(T row) {
    final id = widget.selection!.id(row);
    setState(() => _selected.remove(id) ?? (_selected[id] = row));
  }

  Future<void> _runBulk(BulkAction<T> a) async {
    setState(() => _bulkBusy = true);
    try {
      await a.run(_selected.values.toList());
    } finally {
      if (mounted) {
        setState(() {
          _bulkBusy = false;
          _selected.clear();
        });
      }
    }
  }

  List<TableColumnSpec<T>> _tableColumns(List<T> pageRows) {
    final cols = [
      for (final c in widget.columns!)
        if (!_hidden.contains(c.key)) c,
    ];
    final sel = widget.selection;
    if (sel == null) return cols;
    final onPage = pageRows.where((r) => _selected.containsKey(sel.id(r)));
    final all = pageRows.isNotEmpty && onPage.length == pageRows.length;
    return [
      TableColumnSpec<T>(
        '',
        (context, row) => Checkbox(
          value: _selected.containsKey(sel.id(row)),
          onChanged: _bulkBusy ? null : (_) => _toggle(row),
        ),
        width: 40,
        header: (context) => Checkbox(
          tristate: true,
          value: all ? true : (onPage.isEmpty ? false : null),
          onChanged: _bulkBusy
              ? null
              : (_) => setState(() {
                  if (all) {
                    for (final r in pageRows) {
                      _selected.remove(sel.id(r));
                    }
                  } else {
                    for (final r in pageRows) {
                      _selected[sel.id(r)] = r;
                    }
                  }
                }),
        ),
      ),
      ...cols,
    ];
  }

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(widget.provider.notifier).query;
    _scroll.addListener(() {
      final pos = _scroll.position;
      if (pos.pixels > pos.maxScrollExtent - 300) {
        ref.read(widget.provider.notifier).loadMore();
      }
      final show = pos.pixels > 1200;
      if (show != _showTop) setState(() => _showTop = show);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// When the first page does not fill the screen nothing scrolls, so keep
  /// loading until it does (or there is no more).
  void _fillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final data = ref.read(widget.provider).valueOrNull;
      if (data != null &&
          data.hasMore &&
          !data.loadingMore &&
          data.moreError == null &&
          _scroll.position.maxScrollExtent <= 0) {
        ref.read(widget.provider.notifier).loadMore();
      }
    });
  }

  /// Puts the controller in the mode this layout needs, after the frame.
  void _syncMode(PageMode mode) {
    final controller = ref.read(widget.provider.notifier);
    if (controller.mode == mode) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.setMode(mode);
    });
  }

  void _onSearchChanged(String v) {
    setState(() {}); // show or hide the clear button
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => ref.read(widget.provider.notifier).search(v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(widget.provider);
    final controller = ref.read(widget.provider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final table = widget.columns != null && Breakpoints.isWide(context);
    // Sit above the screen's own action button, if it has one.
    final hasFab = Scaffold.maybeOf(context)?.hasFloatingActionButton ?? false;
    _syncMode(table ? PageMode.paged : PageMode.infinite);

    final header = <Widget>[
      if (widget.searchHint != null || widget.actions.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, Gap.sm),
          child: Row(
            children: [
              if (widget.searchHint != null)
                Expanded(
                  child: SearchBar(
                    controller: _search,
                    hintText: widget.searchHint,
                    leading: const Icon(Icons.search),
                    elevation: const WidgetStatePropertyAll(0),
                    constraints: const BoxConstraints(minHeight: 48),
                    backgroundColor: WidgetStatePropertyAll(
                      scheme.surfaceContainerHigh,
                    ),
                    onChanged: _onSearchChanged,
                    trailing: [
                      if (_search.text.isNotEmpty)
                        IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            controller.search('');
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                )
              else
                const Spacer(),
              for (final a in widget.actions) ...[
                const SizedBox(width: Gap.sm),
                a,
              ],
            ],
          ),
        ),
      if (widget.filters.any((f) => f.compact) ||
          (table && widget.columns!.any((c) => c.hideable)))
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.xs),
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final f in widget.filters.where((f) => f.compact))
                _FilterMenu(
                  spec: f,
                  selected: controller.filters[f.key],
                  onSelected: (v) {
                    setState(_selected.clear);
                    controller.setFilter(f.key, v);
                  },
                ),
              if (table && widget.columns!.any((c) => c.hideable))
                _ColumnsMenu(
                  columns: [
                    for (final c in widget.columns!)
                      if (c.hideable) c.key,
                  ],
                  hidden: _hidden,
                  onToggle: (k) => setState(
                    () => _hidden.contains(k)
                        ? _hidden.remove(k)
                        : _hidden.add(k),
                  ),
                ),
            ],
          ),
        ),
      for (final f in widget.filters.where((f) => !f.compact))
        _FilterRow(
          spec: f,
          selected: controller.filters[f.key],
          onSelected: (v) {
            setState(_selected.clear);
            controller.setFilter(f.key, v);
          },
        ),
      if (table && widget.selection != null && _selected.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.xs),
          child: _BulkBar<T>(
            count: _selected.length,
            actions: widget.selection!.actions,
            busy: _bulkBusy,
            onRun: _runBulk,
            onClear: () => setState(_selected.clear),
          ),
        ),
      SizedBox(
        height: 2,
        child: async.isLoading && async.hasValue
            ? const LinearProgressIndicator(minHeight: 2)
            : null,
      ),
      // The old rows stay on screen, so say that the request failed.
      if (async.hasError && async.hasValue && !async.isLoading)
        _ErrorStrip(error: async.error!, onRetry: controller.retry),
    ];

    Widget body;
    if (async.hasError && !async.hasValue) {
      body = ErrorState(error: async.error!, onRetry: controller.reload);
    } else if (!async.hasValue) {
      body = table
          ? Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: TableSkeleton(columns: widget.columns!.length),
            )
          : const ListSkeleton();
    } else {
      final data = async.requireValue;
      if (data.items.isEmpty) {
        body = EmptyState(
          icon: _search.text.isNotEmpty || controller.filters.isNotEmpty
              ? Icons.search_off_rounded
              : widget.emptyIcon,
          message: widget.emptyMessage,
          action: _search.text.isNotEmpty
              ? TextButton(
                  onPressed: () {
                    _search.clear();
                    controller.search('');
                    setState(() {});
                  },
                  child: const Text('Clear search'),
                )
              : null,
        );
      } else if (table) {
        body = Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                child: AppDataTable<T>(
                  columns: _tableColumns(data.items),
                  rows: data.items,
                  isSelected: widget.selection == null
                      ? null
                      : (r) => _selected.containsKey(widget.selection!.id(r)),
                  onRowTap: widget.onRowTap,
                  busy: async.isLoading,
                ),
              ),
            ),
            PaginationBar(
              page: data.page,
              totalPages: data.totalPages,
              totalCount: data.totalCount,
              pageSize: data.pageSize,
              enabled: !async.isLoading,
              onPage: controller.goToPage,
              onPageSize: controller.setPageSize,
            ),
          ],
        );
      } else {
        _fillViewport();
        body = RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView.separated(
            key: PageStorageKey(widget.provider),
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.xl),
            itemCount: data.items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
            itemBuilder: (context, i) {
              if (i < data.items.length) {
                return widget.itemBuilder(context, data.items[i]);
              }
              return _Footer(state: data, onRetry: controller.loadMore);
            },
          ),
        );
      }
    }

    body = PageStorage(bucket: ref.watch(_scrollMemoryProvider), child: body);

    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: table ? ContentWidth.list : 960,
            ),
            child: Column(
              children: [
                ...header,
                Expanded(child: body),
              ],
            ),
          ),
        ),
        if (!table)
          PositionedDirectional(
            end: Gap.md,
            bottom: hasFab ? 88 : Gap.md,
            child: AnimatedScale(
              duration: Motion.fast,
              scale: _showTop ? 1 : 0,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'Back to top',
                onPressed: () => _scroll.animateTo(
                  0,
                  duration: Motion.slow,
                  curve: Motion.curve,
                ),
                child: const Icon(Icons.vertical_align_top_rounded),
              ),
            ),
          ),
      ],
    );
  }
}

class _ErrorStrip extends StatelessWidget {
  const _ErrorStrip({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final e = error;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, 0),
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm + 4),
        decoration: BoxDecoration(
          color: s.errorContainer,
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: s.onErrorContainer),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                e is Failure ? e.message : 'Could not load the list.',
                style: TextStyle(color: s.onErrorContainer),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: s.onErrorContainer),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.spec,
    required this.selected,
    required this.onSelected,
  });
  final FilterSpec spec;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md,
          vertical: Gap.xs,
        ),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: Text(
                '${spec.label}:',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
          if (!spec.required)
            Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: ChoiceChip(
                label: const Text('All'),
                selected: selected == null,
                onSelected: (_) => onSelected(null),
              ),
            ),
          for (final e in spec.options.entries)
            Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: ChoiceChip(
                label: Text(e.value),
                selected: selected == e.key,
                onSelected: (_) => onSelected(e.key),
              ),
            ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});
  final PagedState<dynamic> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.loadingMore) {
      return const ListSkeleton(count: 2, shrinkWrap: true, padding: 0);
    }
    if (state.moreError != null) {
      final msg = state.moreError is Failure
          ? (state.moreError as Failure).message
          : 'Could not load more.';
      return Padding(
        padding: const EdgeInsets.all(Gap.sm),
        child: Center(
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text('$msg Tap to retry'),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: Text(
          state.hasMore
              ? '${state.totalCount} total'
              : 'All ${state.totalCount} shown',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// A non-paged list (the API returns a plain array). With [columns] it is a
/// table on wide screens.
class SimpleListScreen<T> extends ConsumerWidget {
  const SimpleListScreen({
    super.key,
    required this.provider,
    required this.itemBuilder,
    this.emptyMessage = 'Nothing found',
    this.emptyIcon = Icons.inbox_outlined,
    this.columns,
    this.onRowTap,
  });
  final AutoDisposeFutureProvider<List<T>> provider;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final IconData emptyIcon;
  final List<TableColumnSpec<T>>? columns;
  final ValueChanged<T>? onRowTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    final table = columns != null && Breakpoints.isWide(context);
    return PageStorage(
      bucket: ref.watch(_scrollMemoryProvider),
      child: _content(context, ref, async, table),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<T>> async,
    bool table,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: table ? ContentWidth.list : 960),
        child: async.when(
          loading: () => table
              ? Padding(
                  padding: const EdgeInsets.all(Gap.md),
                  child: TableSkeleton(columns: columns!.length),
                )
              : const ListSkeleton(),
          error: (e, _) =>
              ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
          data: (items) => items.isEmpty
              ? EmptyState(message: emptyMessage, icon: emptyIcon)
              : table
              ? Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(Gap.md),
                        child: AppDataTable<T>(
                          columns: columns!,
                          rows: items,
                          onRowTap: onRowTap,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.md),
                      child: Text(
                        '${items.length} total',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                )
              : RefreshIndicator(
                  onRefresh: () async => ref.refresh(provider.future),
                  child: ListView.separated(
                    key: PageStorageKey(provider),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(Gap.md),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (c, i) => itemBuilder(c, items[i]),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A single object shown as label/value rows.
class DetailRowsScreen<T> extends ConsumerWidget {
  const DetailRowsScreen({
    super.key,
    required this.provider,
    required this.rows,
  });
  final AutoDisposeFutureProvider<T> provider;
  final List<(String, String)> Function(T value) rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: async.when(
          loading: () => const DetailSkeleton(),
          error: (e, _) =>
              ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
          data: (value) => RefreshIndicator(
            onRefresh: () async => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Gap.md),
              children: [
                Card(
                  child: Column(
                    children: [
                      for (final (i, r) in rows(value).indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(r.$1),
                          trailing: Text(
                            r.$2,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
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

/// Standard row card used by the list screens.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.md,
            vertical: Gap.sm + 2,
          ),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: Gap.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Gap.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BulkBar<T> extends StatelessWidget {
  const _BulkBar({
    required this.count,
    required this.actions,
    required this.busy,
    required this.onRun,
    required this.onClear,
  });
  final int count;
  final List<BulkAction<T>> actions;
  final bool busy;
  final ValueChanged<BulkAction<T>> onRun;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: s.secondaryContainer,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md,
          vertical: Gap.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$count selected',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: s.onSecondaryContainer),
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.all(Gap.sm),
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            for (final a in actions)
              Padding(
                padding: const EdgeInsets.only(left: Gap.xs),
                child: TextButton.icon(
                  onPressed: busy ? null : () => onRun(a),
                  icon: a.icon == null ? const SizedBox.shrink() : Icon(a.icon),
                  label: Text(a.label),
                  style: a.destructive
                      ? TextButton.styleFrom(foregroundColor: s.error)
                      : null,
                ),
              ),
            const SizedBox(width: Gap.xs),
            TextButton(
              onPressed: busy ? null : onClear,
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required this.spec,
    required this.selected,
    required this.onSelected,
  });
  final FilterSpec spec;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final current = selected == null
        ? 'All'
        : (spec.options[selected] ?? selected!);
    return MenuAnchor(
      menuChildren: [
        if (!spec.required)
          MenuItemButton(
            leadingIcon: Icon(
              selected == null ? Icons.check_rounded : null,
              size: IconSizes.md,
            ),
            onPressed: () => onSelected(null),
            child: const Text('All'),
          ),
        for (final e in spec.options.entries)
          MenuItemButton(
            leadingIcon: Icon(
              selected == e.key ? Icons.check_rounded : null,
              size: IconSizes.md,
            ),
            onPressed: () => onSelected(e.key),
            child: Text(e.value),
          ),
      ],
      builder: (context, menu, _) => OutlinedButton.icon(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: const Icon(Icons.arrow_drop_down_rounded),
        iconAlignment: IconAlignment.end,
        label: Text('${spec.label}: $current'),
        style: selected == null
            ? null
            : OutlinedButton.styleFrom(
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
              ),
      ),
    );
  }
}

class _ColumnsMenu extends StatelessWidget {
  const _ColumnsMenu({
    required this.columns,
    required this.hidden,
    required this.onToggle,
  });
  final List<String> columns;
  final Set<String> hidden;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final c in columns)
        CheckboxMenuButton(
          value: !hidden.contains(c),
          closeOnActivate: false,
          onChanged: (_) => onToggle(c),
          child: Text(c),
        ),
    ],
    builder: (context, menu, _) => OutlinedButton.icon(
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      icon: const Icon(Icons.view_column_outlined),
      label: const Text('Columns'),
    ),
  );
}
